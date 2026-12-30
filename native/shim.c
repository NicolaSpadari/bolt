#include <stdbool.h>
#include <string.h>
#include <time.h>
#include <tree_sitter/api.h>
#include <unistd.h>

typedef struct {
  TSPoint start_at, end_at;
  uint32_t start, end, index;
} BoltCapture;

int64_t bolt_next_match(TSQueryCursor *cursor, BoltCapture *out, size_t room, uint32_t *pattern) {
  TSQueryMatch match;
  if (!ts_query_cursor_next_match(cursor, &match)) return -1;
  *pattern = match.pattern_index;
  size_t n = match.capture_count < room ? match.capture_count : room;
  for (size_t i = 0; i < n; i++) {
    TSNode node = match.captures[i].node;
    out[i] = (BoltCapture){ts_node_start_point(node), ts_node_end_point(node), ts_node_start_byte(node),
                           ts_node_end_byte(node), match.captures[i].index};
  }
  return (int64_t)n;
}

static size_t put(uint8_t *out, size_t room, size_t at, const char *text, size_t len) {
  if (at + len <= room) memcpy(out + at, text, len);
  return at + len;
}

size_t bolt_capture_name(const TSQuery *query, uint32_t index, uint8_t *out, size_t room) {
  uint32_t len;
  const char *name = ts_query_capture_name_for_id(query, index, &len);
  return put(out, room, 0, name, len);
}

/* One predicate per 0x1E, one part per 0x1F; a part starts with '@' (capture) or '=' (string). */
size_t bolt_predicates(const TSQuery *query, uint32_t pattern, uint8_t *out, size_t room) {
  uint32_t count, len;
  size_t at = 0;
  const TSQueryPredicateStep *steps = ts_query_predicates_for_pattern(query, pattern, &count);
  for (uint32_t i = 0; i < count; i++) {
    if (steps[i].type == TSQueryPredicateStepTypeDone) {
      at = put(out, room, at, "\x1e", 1);
      continue;
    }
    bool capture = steps[i].type == TSQueryPredicateStepTypeCapture;
    const char *text = capture ? ts_query_capture_name_for_id(query, steps[i].value_id, &len)
                               : ts_query_string_value_for_id(query, steps[i].value_id, &len);
    at = put(out, room, at, capture ? "@" : "=", 1);
    at = put(out, room, at, text, len);
    at = put(out, room, at, "\x1f", 1);
  }
  return at;
}

/* What closes `type`, or what opens it: brackets as the grammars name them. */
static const char *partner_of(const char *type, bool *opens) {
  static const char *pairs[][2] = {{"{", "}"}, {"(", ")"}, {"[", "]"}, {"${", "}"}, {"{{", "}}"}};
  for (size_t i = 0; i < sizeof pairs / sizeof *pairs; i++) {
    if (!strcmp(type, pairs[i][0])) return *opens = true, pairs[i][1];
    if (!strcmp(type, pairs[i][1])) return *opens = false, pairs[i][0];
  }
  return NULL;
}

/* The first byte of the bracket that goes with the one at `at`; -1 when what is there is no bracket to the language, as in a string;
 * -2 when the tree can't tell, because the code around is broken. */
int64_t bolt_partner(const TSTree *tree, uint32_t at) {
  TSNode node = ts_node_descendant_for_byte_range(ts_tree_root_node(tree), at, at + 1);
  bool opens;
  if (ts_node_is_null(node) || ts_node_start_byte(node) > at || ts_node_end_byte(node) <= at) return -2;
  const char *want = partner_of(ts_node_type(node), &opens);
  if (!want) return ts_node_child_count(node) > 0 ? -2 : -1;
  TSNode other = node;
  for (;;) {
    other = opens ? ts_node_next_sibling(other) : ts_node_prev_sibling(other);
    if (ts_node_is_null(other)) return -2;
    const char *type = ts_node_type(other);
    if (!strcmp(type, want) || (!opens && !strcmp(want, "{") && !strcmp(type, "${"))) break;
  }
  if (ts_node_is_missing(other)) return -2;
  return opens ? ts_node_end_byte(other) - 1 : ts_node_start_byte(other) + (!strcmp(ts_node_type(other), "${") ? 1 : 0);
}

/* `at` is among the tags of JSX, where `//` is text: not in an attribute, nor in the code between braces. */
bool bolt_in_jsx(const TSTree *tree, uint32_t at) {
  TSNode node = ts_node_descendant_for_byte_range(ts_tree_root_node(tree), at, at + 1);
  for (; !ts_node_is_null(node); node = ts_node_parent(node)) {
    const char *type = ts_node_type(node);
    if (!strcmp(type, "jsx_attribute")) return false;
    if (!strcmp(type, "jsx_expression")) {
      if (ts_node_start_byte(node) != at) return false;
      continue;
    }
    if (!strncmp(type, "jsx_", 4)) return true;
    if (!strcmp(type, "program") || !strcmp(type, "statement_block")) return false;
  }
  return false;
}

/* What this thread has really worked, without the time it was made to wait. */
uint64_t bolt_worked_ns(void) { return clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID); }

/* The smallest node that holds these bytes and more; an empty range is content with the node it stands in or touches. */
bool bolt_around(const TSTree *tree, uint32_t from, uint32_t to, uint32_t *start, uint32_t *end) {
  TSNode node = ts_node_descendant_for_byte_range(ts_tree_root_node(tree), from, to);
  while (!ts_node_is_null(node) && ts_node_start_byte(node) >= from && ts_node_end_byte(node) <= to) node = ts_node_parent(node);
  if (ts_node_is_null(node)) return false;
  *start = ts_node_start_byte(node);
  *end = ts_node_end_byte(node);
  return true;
}

/* The node after the one that holds the range, or before it: of its parent when it has none. */
bool bolt_beside(const TSTree *tree, uint32_t from, uint32_t to, bool next, uint32_t *start, uint32_t *end) {
  TSNode node = ts_node_descendant_for_byte_range(ts_tree_root_node(tree), from, to);
  while (!ts_node_is_null(node)) {
    TSNode other = next ? ts_node_next_sibling(node) : ts_node_prev_sibling(node);
    if (!ts_node_is_null(other)) {
      *start = ts_node_start_byte(other);
      *end = ts_node_end_byte(other);
      return true;
    }
    node = ts_node_parent(node);
  }
  return false;
}

void bolt_end(void) { _exit(0); }
