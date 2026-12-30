(atx_heading) @title
(setext_heading) @title

[(indented_code_block) (code_fence_content) (link_title)] @text.literal
[(fenced_code_block_delimiter) (thematic_break) (block_quote_marker) (block_continuation)] @punctuation.markup
(info_string) @label

(link_destination) @link_uri
(link_label) @link_text

[
  (list_marker_plus)
  (list_marker_minus)
  (list_marker_star)
  (list_marker_dot)
  (list_marker_parenthesis)
  (task_list_marker_checked)
  (task_list_marker_unchecked)
] @punctuation.list_marker

[(pipe_table_delimiter_row) "|"] @punctuation.markup
(backslash_escape) @string.escape
