# Bolt custom features: behaviour spec for the Blood rewrite

Source: the branch `bolt-rust` at `ebe3daec46` (read 2026-12-29). Paths below are relative to that repo.
Bolt is GPL-3 (Zed fork): this file describes behaviour only, **do not copy its code**. VS Code is MIT, so its git
extension source may be read and ported with the notice.

Short names: `scm` = `crates/bolt_scm/src/bolt_scm.rs`, `merge` = `crates/bolt_scm/src/merge_picker.rs`,
`stash` = `crates/bolt_scm/src/stash_picker.rs`, `search` = `crates/bolt_search_panel/src/bolt_search_panel.rs`,
`i18n` = `crates/bolt_i18n/src/bolt_i18n.rs`, `iconify` = `crates/bolt_iconify/src/bolt_iconify.rs`,
`nesting` = `crates/project_panel/src/bolt_nesting.rs`, `footer` = `crates/title_bar/src/bolt_project_status.rs`,
`backend` = `crates/git/src/repository.rs`, `store` = `crates/project/src/git_store.rs`, `P` = `PROGRESS.md`.

**[CHECK]** marks behaviour of the current code that looks wrong or differs from VS Code or from the docs. Decide, do
not reproduce it blindly. These come from reading the code; nothing was run.

## 0. User rules for every feature
- VS Code is the behaviour reference. Read its real source first and port the exact rule; no guessing. A guessed
  Publish/Sync rule made Sync attempt a push of a feature branch to `main` (P:407).
- The look stays Bolt/Zed: fonts, icons, sizes, spacing, theme colours (P:39).
- Simplest approach, only what was asked. No Electron, webviews or extension host (P:9).
- No AI, telemetry, collaboration, account, auto-update, debugger, remote dev, REPL, vim (P:34, P:41).
- Own config, data, log, cache dirs and instance port; never share them with an installed Zed (P:14).

## 1. Git safety rules (complete list)
| # | Rule | Ref |
|---|---|---|
| 1 | Every new branch: `git checkout -q -b <name> --no-track <base>`; base = chosen ref, or `HEAD` for Create Branch. Without `--no-track`, a branch from `origin/main` tracks `main` and Sync pushes to `main` | merge:526-535 |
| 2 | A new branch therefore has no upstream, shows Publish Branch, and gets its **own** remote branch on publish | merge:526, P:167 |
| 3 | Push always uses an explicit refspec: `git push <remote> <local>:<remote branch>`. Remote branch = upstream's branch name if tracked, else the local name. Never a bare `git push` | scm:1194-1199, backend:2937-2944 |
| 4 | No tracked upstream: add `--set-upstream` and push `<local>:<local>` | scm:1210-1211 |
| 5 | **Sync** with a tracked upstream: pull first; if the pull fails, stop (no push). Then run `git rev-list --count @{upstream}..HEAD` and push only if > 0. If the count fails, push (VS Code does too) | scm:1221-1277, 2160 |
| 6 | Count after the pull, live. The cached ahead count can predate the pull or a commit just made by Commit & Sync | scm:1221 |
| 7 | Rule 5 covers Sync only. Explicit Push, Publish and Commit & Push always run the push | scm:1206-1223 |
| 8 | Force push: only `--force-with-lease`, never `--force`, always after the confirmation in 2.8. With no tracked upstream it becomes a normal `--set-upstream` push | scm:1210-1216, 1351 |
| 9 | Force is never combined with Sync, and never the default of any button | scm:1158 |
| 10 | Detached HEAD: pull, push and sync refuse with `HEAD is detached: check out a branch first.` Fetch is allowed | scm:1174-1184 |
| 11 | One remote operation at a time; further requests are ignored while one runs | scm:1168, 1373 |
| 12 | Merge: `git merge --no-commit --no-ff <branch>`: never commits by itself, never fast-forwards | merge:408-411 |
| 13 | Commit is refused while a Merge Changes group exists | scm:1020-1034 |
| 14 | Staging a possibly unresolved conflict asks first (2.5) | scm:698 |
| 15 | Delete branch: `git branch -d`; `-D` only after git says "not fully merged" and the user confirms | merge:341-391 |
| 16 | Delete remote branch: `git push <remote> :<branch>`. `git branch -dr` is wrong: it only drops the local tracking ref | scm:1307, P:193 |
| 17 | The current branch is not offered for deletion; its upstream and `*/HEAD` are not offered for remote deletion | merge:45-53 |
| 18 | Untracked files are discarded to the system trash, never unlinked | scm:873-883 |
| 19 | Credentials: git's askpass prompts open a modal (operation name + git's prompt), cancellable | scm:977 |

Gaps to decide on:
- **[CHECK]** Delete Remote Branch has no confirmation (same as VS Code). It is one Enter away from deleting a shared
  branch.
- **[CHECK]** No `--force-if-includes`. A fetch just before a force push refreshes the lease and hides others' commits.
  VS Code has it behind `git.useForcePushIfIncludes`, git >= 2.30 (`notes/vscode-git-commands.md`, git.pushForce).
- **[CHECK]** The native branch popover creates branches with `git switch -c <name> [<default branch>]`, without
  `--no-track` (backend:2507-2528). Use rule 1 everywhere in Blood.
- Remote choice without an upstream: the branch's configured remote (`<branch>@{push}` for a push), else `origin`, else
  the first one listed (scm:1230-1249; list order is not stable, VS Code asks when there are several). None:
  `No remote available. Add a remote to be able to publish changes.`

## 2. Source Control panel
Left dock, `ctrl-shift-g` toggles focus (focus lands in the message input), tooltip "Source Control", default width 300,
activity-bar badge = number of rows (a file both staged and changed counts twice) (scm:2310-2361, 654).
No repository: `The folder currently open doesn't have a git repository.` (scm:2275).
The status is never read halfway through a git command, also one from a terminal: while `.git/index.lock` is there the reading waits (5 s at most), and it is done
again when the index or HEAD moved meanwhile. The explorer's colors follow the same rule.

### 2.1 Layout, top to bottom
1. Header at tab-bar height: label "Changes", then Refresh, Undo Last Commit, Merge Branch
   (tooltip `Merge Branch… (no commit, no fast-forward)`), "…" (`More Actions…`) (scm:1610).
2. Progress bar on the header's bottom edge (2.10).
3. Message input. 4. Split button: main action + dropdown.
5. Virtualised list: sections and rows, 1.75rem high (scm:99, 2282).

### 2.2 Message input (scm:1709-1757)
- Placeholder: `Message (⌘⏎ to commit on "<branch>")`; detached: `Message (⌘⏎ to commit)`. Truncated with an ellipsis.
- Wraps and grows from 1 to 10 lines, then scrolls. Enter = new line, `cmd-enter` = commit
  (`assets/keymaps/default-macos.json:1811`). The first spec asked for a single line; the user later chose this (P:252).
- Commit-message language, buffer font, no auto-closing brackets, Cut / Copy / Paste context menu.
- The text belongs to the repository, so switching repository switches the message (scm:400-462).
- Focused border when it holds focus. The input redraws the panel on each edit.
- Pitfalls solved: an auto-height editor placed directly in a flex row is measured at min-content width, wraps every
  character and looks empty (give it full width); the placeholder must use the editor's font and left margin, or the
  cursor covers its first glyph (P:255-259, P:170).

### 2.3 Main button (scm:1122-1154, 1663-1701)
First match wins:

| Condition | Label | Click |
|---|---|---|
| Any row, or a merge in progress (merge message present) | `Commit` | commit |
| Detached HEAD | `Commit`, disabled | none |
| Branch has no upstream | `Publish Branch` | push with `--set-upstream` |
| Ahead or behind > 0 | `Sync Changes n↓ m↑` (zero parts hidden, behind first) | Sync |
| Otherwise | `Commit`, disabled | none |

- While busy the button is disabled: `Committing…`, `Fetching…`, `Pulling…`, `Pushing…`, `Syncing…`; the last four with a
  spinner. Typed text alone does not enable Commit.
- The merge condition matters: a clean merge with no differences must still be committable.
- Upstream configured but deleted on the remote ("gone"): the button shows a disabled Commit, yet Push republishes with
  `--set-upstream`. **[CHECK]** VS Code's current rule before porting.
- Dropdown (always enabled): `Commit`, `Commit (Amend)`, `Commit & Push`, `Commit & Sync` (scm:1832-1848).

### 2.4 Commit (scm:1008-1104)
1. Merge Changes group present: prompt `There are still merge conflicts. Resolve and stage them before committing.` [OK].
2. Message trimmed. Empty + amend: reuse the full HEAD message. Still empty: focus the input, nothing else.
3. Nothing staged, no rows, not amend: `There are no changes to commit.` [OK].
4. Something staged: commit the index only.
5. Nothing staged: smart commit without asking = stage **everything, untracked included** (the effect of `git add -A`),
   then commit. First save the repo's dirty buffers, then read a fresh `git status`; skip ignored and conflicted files
   (store:10419-10478).
6. `git commit --quiet -m <message> --cleanup=strip [--amend]` (backend:2855-2863); hooks run.
7. Success: clear the input, rescan, then run Push or Sync if requested. Failure: toast, log
   `bolt_scm: git commit failed`, message kept, no push. Files staged by step 5 stay staged.
- Pitfalls solved: staging from the displayed list missed files saved a moment earlier by autosave on focus change
  (P:435); staging tracked files only left new files out (P:441); without the rescan the merge still looked open and a
  second commit failed (P:196).
- **[CHECK]** `cmd-enter` does not test for a commit already running (only the button is disabled); guard it.
- **[CHECK]** Amend with nothing staged also stages everything, so "amend the message only" is impossible with a dirty
  tree.

### 2.5 Groups and rows
- Groups in order: `Merge Changes`, `Staged Changes`, `Changes`. The first two are hidden when empty; `Changes` always
  shows. Count on the right, chevron, click toggles. Sorted by path (scm:608-619, 1864).
- Conflicted files are only in Merge Changes. Once staged they move to Staged. Untracked files are in Changes.
- A partially staged file is in both Staged and Changes.
- Collapse state survives a group becoming empty, and resets to expanded only when there are no changes at all.
  Staging must **not** re-expand Staged (asked on 10-19, reverted by the user on 10-22) (scm:620-625, P:445).
- Row: file icon, status icon, name, dimmed directory (truncated from its start). Deleted: strikethrough, dimmed.
  Colours: conflict, added, modified, deleted. Setting `status_style: label_color` colours the name instead of showing
  the icon (scm:2008-2124).
- **[CHECK]** Docs promise a coloured status letter and a `path • Index Modified` tooltip (P:121). The code has a status
  icon and no row tooltip.
- Actions exist only on the hovered row/header, so names get the full width otherwise. Clicks on them do not reach the
  row (scm:1963).

| Where | Hover actions |
|---|---|
| Merge row / header | Open File (row) · Stage (conflict check) |
| Staged row / header | Open File (row) · Unstage |
| Changes row / header | Open File (row) · Discard · Stage |

- Open File is hidden for deleted files and opens a permanent tab.
- Commands: stage `git update-index --add --remove -- <paths>`, unstage `git reset --quiet -- <paths>`
  (backend:2663, 2691). VS Code uses `git add -A -- <paths>` and `git reset -q HEAD -- <paths>`. On a repo without
  commits unstage needs `git rm --cached -r`.
- Conflict check: unresolved = both-modified or both-added file still holding a line equal to `=======` or starting with
  7 `<` or `>` followed by whitespace; every other conflict type counts as unresolved, except deleted-by-one-side, which
  stages directly. Read from disk. Prompt: `Are you sure you want to stage <file> with merge conflicts?` or
  `… stage <n> files with merge conflicts?` [Yes, Cancel]. One question covers the whole batch (scm:698-780, 2184).
- Menu `Stage All Changes` stages the Changes group only, never conflicts (scm:1543).

### 2.6 Discard: as VS Code, not as Bolt (user's decision, 2026-12-29)
Read from `microsoft/vscode` at `ad79150669`, `extensions/git/src`: `repository.ts` `clean` / `_clean`, `git.ts` `checkout`,
`commands.ts` `_cleanAll`, `_cleanTrackedChanges`, `_cleanUntrackedChanges`.

- Only rows of the Changes group (working tree and untracked). Staged rows have no discard.
- **Tracked: `git checkout -q -- <paths>`**, with no tree name: it restores from the **index**, so the staged part survives.
  Paths are split in chunks when the command line gets too long. "On a branch yet to be born" is ignored.
- **Untracked or ignored: to the trash.** If the trash fails, ask `Failed to delete using the Trash. Do you want to permanently
  delete instead?` [Delete File / Delete All n Files], then `git clean`. A file staged as added is tracked: never trash it.
- Submodules are updated instead of checked out.
- The rows leave the list as soon as git finishes (optimistic update), then status is read again.

| Rows | Question | Button |
|---|---|---|
| 1 tracked | `Are you sure you want to discard changes in '<name>'?` | Discard File |
| n tracked | `Are you sure you want to discard ALL changes in n files?` + `This is IRREVERSIBLE! Your current working set will be FOREVER LOST if you proceed.` | Discard All n Files |
| only deleted files | `Are you sure you want to restore '<name>'?` / `... restore ALL n files?` | Restore File / Restore All n Files |
| 1 or n untracked | `Are you sure you want to DELETE the following untracked file: '<name>'?` / `... DELETE the n untracked files?`, detail `You can restore this file from the Trash.` | Move to Trash |
| both kinds | the untracked question, then the tracked one, then the IRREVERSIBLE text | Discard All n Tracked Files, Discard All n Files |

What Bolt does instead: `git checkout HEAD -- <paths>`, which also drops the staged part, and it trashes files staged as added.

### 2.7 Opening rows (scm:898-975, P:448)
| Row | Opens |
|---|---|
| Changes, tracked | diff Index ↔ Working Tree, title `<file> (Working Tree)`, hunks can be staged or restored |
| Staged | diff HEAD ↔ Index, title `<file> (Index)`, read-only, hunks can be unstaged |
| Deleted | the same diffs, title `<file> (Deleted)`, read-only (typing would recreate the file on save) |
| Untracked, Merge Changes | the plain file (conflict buttons exist only there) |

- Single click = preview tab replacing the previous preview in place; double click = permanent. An open diff is focused,
  and a double click pins it. The two diffs of one file are separate tabs (`crates/git_ui/src/solo_diff_view.rs:85`).
- Unified diff by default (user preference). Never show HEAD ↔ working tree here: staged edits stayed visible (P:448).
- Auto-reveal: when the active tab changes, select its file and scroll it to the centre, searching Changes, then Staged,
  then Merge, expanding its group. Nothing changes if it is already selected or not listed. The selection survives
  refreshes (same group + path) (scm:511-561, 626).

### 2.8 "…" menu (scm:1500-1608)
| Entry | Behaviour |
|---|---|
| Pull | `git pull <remote>`; without an upstream `git pull <remote> <branch>` |
| Push | rules 3-4 (publishes when there is no upstream) |
| Clone, Checkout to… | native modal / branch picker (2.9) |
| Fetch | `git fetch --all` |
| Commit › Commit, Undo Last Commit | 2.4; undo below |
| Changes › Stage All / Unstage All / Discard All Changes | 2.5, 2.6; Discard All = Changes group only |
| Pull, Push › Sync, Pull, Pull (Rebase), Push, Push (Force), Fetch | Rebase = `git pull --rebase <remote>` |
| Branch › Merge…, Create Branch…, Create Branch From…, Rename Branch…, Delete Branch…, Delete Remote Branch… | 2.9; rename = `git branch -m <old> <new>` |
| Stash › Stash, Stash (Include Untracked), Stash Staged, Apply Latest Stash, Apply Stash…, Pop Latest Stash, Pop Stash…, Drop Stash…, Drop All Stashes…, View Stash… | below |
| Worktrees › Worktrees… | native picker |

- Undo Last Commit: remember HEAD's message, `git reset --soft HEAD^`, put the message in the input. Asks only when the
  commit is on a remote ref (`git for-each-ref --contains HEAD refs/remotes/`): `Are you sure?` +
  `This commit was already pushed to <refs>.` [Uncommit, Cancel] (`crates/git_ui/src/git_panel.rs:4514`,
  backend:3121). The first commit has no `HEAD^`: VS Code uses `git update-ref -d HEAD`. The user kept Zed's rule rather
  than VS Code's (which asks only for merge commits) (P:201).
- Force push prompt: `You are about to force push your changes, this can be destructive and could inadvertently overwrite
  changes made by others.` / `Are you sure to continue?` [OK, Cancel] (scm:1351).
- Stash creation asks for an optional message, then `git stash push --quiet --include-untracked [--message m] -- <paths>`:
  "Stash" passes every changed path that is not a new file (does nothing if there are none: an empty path list would
  stash everything), "Include Untracked" passes all. "Stash Staged" = `git stash push --quiet --staged [--message m]`,
  git >= 2.35, no paths, otherwise unstaged hunks of the same file go too (backend:2708-2751, store:8464-8493).
- Latest: `git stash apply` / `git stash pop`. Chosen: `… stash@{n}`.
- Drop: `Are you sure you want to drop the stash: <message>?` [Yes, Cancel], then `git stash drop stash@{n}`.
- Drop all: `Are you sure you want to drop ALL stashes?` + `There is 1 stash that will be subject to pruning, and MAY BE
  IMPOSSIBLE TO RECOVER.` (plural `There are <n> stashes that …`) [Yes, Cancel]. Bolt drops `stash@{0}` n times and stops
  at the first error; `git stash clear` is simpler (scm:1457).
- Remote results are toasts (icon, dismiss): `Fetch: Already up to date`, `Synchronized with remotes`,
  `Pull: Already up to date`, `Received <n> file changes from <remote>`, …; after a push, a button opens the
  create/view pull request link. A Sync that pushed shows only the push toast; one that did not shows the pull toast
  (scm:1271-1294, 1424). Errors: toast + log line.

### 2.9 Pickers
Common: modal, case-insensitive substring filter with highlighted matches, first row selected after each filter.
**Mouse hover must not change the selection**: filtered rows slide under a still mouse and Enter picked the wrong one
(merge:116, P:428).

Branch pickers (merge:26-296), sorted by most recent commit:

| Mode | Placeholder | Lists |
|---|---|---|
| Merge | `Select a branch to merge into "<current>"` | local + remote, not current |
| Create From | `Select a ref to create the branch from` | local + remote |
| Delete | `Select a branch to delete` | local, not current |
| Delete Remote | `Select a remote branch to delete` | remote, not `*/HEAD`, not current upstream |

- Row: name, `n↓ m↑` against its own upstream (**zeros hidden**, unlike VS Code: user wish), relative date; second line
  `author • subject`. The same counts appear in the branch switcher (P:260).
- Remote branch names split at the first `/` into remote + branch.
- Name step (Create Branch / From): placeholder `Branch name (from "<base>")`; one row
  `Create branch "<name>" from "<base>"` or `Branch "<name>" already exists` (Enter does nothing). Trim, spaces become
  `-`. Then rule 1 + rescan (merge:469-595).
- Delete: refused by git → `The branch "<name>" is not fully merged. Delete anyway?` [Delete Branch, Cancel] → `-D`.
  Bolt detects it in English stderr; run git with `LC_ALL=C`.
- Merge outcome toasts: `Merged "<b>" into "<cur>" (not committed: review and commit).` /
  `Merging "<b>" into "<cur>" has conflicts: resolve them in Merge Changes.` / `Merge of "<b>" failed: <output>`
  (merge:417-447).
- Checkout to… (backend:2453-2505): local → `git checkout <name>`; remote with a same-named local branch →
  `git branch --set-upstream-to <remote/b> <b>` then checkout; else `git branch --track <b> <remote/b>` then checkout.
- Stash pickers, one per action (Enter does what the menu item said; Zed's always applied): placeholder
  `Pick a stash to apply|pop|drop|view`, rows `#<n>: <message>` + `<relative date> • <branch>`, empty
  `This repository has no stashes.` View opens the stash as a read-only multi-file diff (stash).

### 2.10 State, refresh, progress
- **Merge message prefill** (scm:479-501, 2197): when `.git/MERGE_MSG` changes, take its first line that is neither blank
  nor a `#` comment. Write it only if the input is empty or still holds the previous prefill. So it appears on merge,
  disappears on `git merge --abort` (terminal included), never overwrites typed text, and once cleared by the user stays
  cleared. Watch the file itself: git writes it after the index, so a scan triggered by the index can miss it (P:196).
- **Optimistic rows** (scm:585-599): when the git command has *finished* successfully, move the rows at once (staged →
  Staged only, unstaged → Changes only, reverted → gone), until the next scan replaces the state. Reason: index watcher +
  full scan took 150-370 ms and felt slow, while git itself took ≤ 60 ms (P:239).
- **Rescan** (status, branch, ahead/behind, stashes, merge message) right after every own operation, without waiting for
  the watcher: stage, unstage, discard, commit, merge, branch create/delete, checkout, fetch, pull, push, also on
  failure. Moving remote refs alone does not trigger the watcher (scm:784, 1411).
- Redraw also on: active repository change, HEAD, branch list, stash and settings changes. The panel follows one active
  repository; there is no repositories section.
- Git operations of one repository run one at a time in a queue.
- **Progress bar**: 2 px, infinite, a bit 2% wide crossing in 4 s and stretching to 3× mid-way. Appears at once, hides
  300 ms after the last job. Counts writes and status refreshes, not reads like diff, blame or show (scm:66-96, 791, 2217).

### 2.11 Rejected by the user (do not add)
View & Sort, tree view, Tags, Show Git Output, branch-picker extras, keyboard navigation in the list, partial-staging UX
in the panel (P:126) · commit graph button (P:128) · Remote submenu (P:192) · a Commit ✓ in the header (P:400) · a separate
three-way merge panel (P:410) · a "Commit Tracked" button (P:443) · AI
messages. `notes/vscode-scm-parity.md` lists more rows (multi-select, context menu, input validation) that were never
built: do not treat ⏳ there as a request.

## 3. Footer: project, branch, sync, repository
Status bar, bottom left (footer:9-110). In order:
1. Folder icon + project name (`<repo>`, or `<repo>/<subdir>` when a subfolder is open). The name is also in the title
   bar; the branch is only here. Muted colour (P:317).
2. Linked worktree name, if any, then the branch button → popover with Branches / Stashes tabs and, on Branches,
   `Create From…` (opens 2.9 Create From) (`crates/git_ui/src/git_picker.rs:198`). Detached: `Create Branch`.
3. Sync or Publish, from the branch state only (local changes do not matter):
   - upstream: sync icon, plus `n↓ m↑` with **both** numbers when either is > 0. Click = Sync, rule 5.
   - no upstream: cloud-upload icon, tooltip `Publish Branch`.
   - while a sync, pull or push runs (not a fetch): a spinner in place of the icon, tooltip `Synchronizing Changes…`.
   - Tooltips: `Synchronize Changes`, `Pull <n> commits from <r>/<b>`, `Push <m> commits to <r>/<b>`,
     `Pull <n> and push <m> commits between <r>/<b>`.
4. GitHub / GitLab / Bitbucket icon, `Open Repository in Browser`: `origin` URL (else `upstream`) turned into
   `https://host/owner/repo` (scp, ssh, git, http forms; user, port and `.git` dropped). Hidden without one (footer:184).
- **Checkout feedback**: from the request until the *status scan after* the checkout, show the target branch with a
  spinner, not clickable. Slow `post-checkout` hooks (~2.5 s) left the old name visible and the user retried; ending the
  state with the command alone made the old name flash back (store:10480-10507, P:432-439).
- Bug solved: a Sync that had nothing to push still pushed and said so (P:247).

## 4. Sidebar search
Left dock between Explorer and Source Control; replaces the multibuffer search as default. `cmd-shift-f` opens it, seeds
the query with the editor selection (one line only) and selects all; `cmd-shift-h` also shows Replace and focuses it when
a query exists (search:70-103).
- Header: Refresh, `Clear Search Results`, `Collapse All` / `Expand All`.
- Query (`Search`) with toggles Match Case, Match Whole Word, Use Regular Expression. A chevron shows the `Replace` row
  with Replace All. "…" (`Toggle Search Details`) floats under the inputs, taking no height, and shows
  `files to include` / `files to exclude` (placeholders `e.g. *.ts, src/**/include` / `…/exclude`) with the toggle
  `Use Exclude Settings and Ignore Files` (on by default).
- Globs: comma separated, commas inside `{}` kept, `\` escapes. They apply only while the details are shown. With more
  than one root they match against the full path (search:291-338, 1275).
- Runs 250 ms after typing; Enter runs at once when there are no results. Results stream in, sorted by path. An empty
  query clears; an invalid regex or glob shows the error in red.
- Summary: `<n> results in <m> files` (singular forms), `Searching…`, `No results found.`, suffix
  ` (search limit reached)`.
- File row: chevron, icon, name, dimmed directory, count; click collapses. Match row: line without indentation, at most
  24 characters before the match (then `…`), match highlighted. With Replace shown: old text struck through on red, new
  text on green; regex captures expanded (search:1193-1265).
- Click = open at the match in a preview tab, centred and selected, focus stays in the panel; double click = permanent +
  focus. Up / down select rows, Enter opens (permanent, focused) or toggles a file; with no selection, the first match.
- Same header, input and row sizes as section 2. Hover: Replace (only with the replace row) and Dismiss, on matches and files. Dismiss only hides the result.
- Replace edits the buffer and **saves the file**, without opening it and **without asking**, Replace All included.
- Live refresh, 600 ms after an edit to a file with results or a change on disk to a non-ignored file. Keeps
  user-collapsed files collapsed; a new search expands all (search:276, 340).
  **[CHECK]** A refresh brings dismissed results back and clears the selection.
- Rejected: query history, tree view, Open in Editor (P:140).

## 5. File nesting in the Explorer
Always on, no setting (P:143). Files only, same directory, one level, collapsed by default, case-insensitive.
- Patterns: antfu's list. Key = parent name with at most one `*`; values = comma-separated globs where `$(capture)` is what
  the `*` matched. Order: exact keys before wildcard ones, then longer keys, then alphabetical; the first parent to claim
  a file keeps it. A nested file that has children passes them to its own top-level parent; guard against cycles
  (nesting:72-98, 234-287).
- Chevron on parents; nested files right after the parent, one level deeper, indent guides too.
- Click on a parent opens it **and** toggles. → expands, ← collapses; ← on a nested file collapses its group and selects
  the parent. Selecting or revealing a nested file expands its group (`crates/project_panel/src/project_panel.rs:1535,
  1550, 4683, 6678`).
- A collapsed parent shows its git status combined with its children's, the worst diagnostic severity, and summed counts
  (nesting:215-231, 415).
- Explorer defaults: chevron + folder icon, root row hidden, no chevron on empty folders.

## 6. Merge conflicts in the editor
- Buttons above each conflict: `Accept Current Change`, `Accept Incoming Change`, `Accept Both Changes` (current first);
  coloured current/incoming blocks (`crates/git_ui/src/conflict_view.rs:336-410`). They edit the buffer only: the user
  saves, then stages.
- Conflicts are full-width marks in the scrollbar, refreshed as they are resolved (`crates/editor/src/element.rs:6525`).
- This plus the panel's Merge Changes group is all the user wants; no merge editor (P:410).

## 7. Translated labels in place of i18n keys
Full rules: `notes/bolt-i18n.md` (the user's own spec, reusable as is). Model: x18n in-place mode.
- `t("main.close")` shows the value instead of the key, in the inlay-hint colour. A row holding a cursor or selection
  shows the raw key. Hover: the key, plus the full value if it was cut. Longer than `max_length` (40): cut with `…`.
  Newlines become a space.
- Missing key: raw, warning colour. A key naming a group: untouched. If no locale file is found, report nothing at all,
  or every `t()` in unrelated projects turns yellow (i18n:383).
- Functions: vue-i18n, Laravel, plus setting `functions`; `keypath="…"`; preceded by a non-word character; longest name
  first (i18n:43-63, 450). Template literals with `${` are skipped.
- Interpolation: `{name}` → `{expression passed}`; string literals are filled in; `{0}` arrays; Laravel `:name`;
  `<i18n-t>` slots. Plural form only when a count is passed: a literal picks the form, an expression shows the last one
  (i18n:494-657).
- Sources: nearest ancestor with `package.json` or `composer.json`, dirs `i18n/locales`, `locales`, `lang`,
  `src/locales`, `src/i18n`, `src/lang`, `resources/lang`, then absolute `paths`. In each: `<locale>/*.json|php`
  (file name = key prefix), `<locale>.json`, `translations_<locale>.json`. The first source wins. Cached by mtime.
  Accept a UTF-8 BOM. PHP: a literal `return [ … ]` / `array( … )` parser, non-literals skipped (i18n:726-858, 895).
- Settings `i18n`: `enabled`, `locale` (`en`), `paths`, `functions`, `max_length`, `projects` (root → extra paths and
  functions; needed for a frontend whose texts are in the `resources/lang` of its Laravel backend + `$lang`).
- Scan 150 ms after an edit, in the background, files up to 2 MB. Changes to locale files show at the next scan only.
- Pitfall solved: these replacements were saved as user folds and came back as a bare `⋯`. Never persist them (P:335).

## 8. Iconify icons inline
Model: antfu's Iconify IntelliSense. Setting `iconify` (default on).
- `ph:bed`, `i-ph:bed`, `i-lucide-check` are replaced by the icon, in the text colour, at font size. On a cursor row:
  icon, then the name dimmed by 40% (iconify:180-265).
- Icons come only from the nearest `node_modules` with `@iconify-json/<prefix>/icons.json` or
  `@iconify/json/json/<prefix>.json`: no network, unknown prefixes do nothing (iconify:287-328).
- Match only when not touching letters, digits, `-`, `_`, `:`, `/`. For the dash form try the longest installed prefix
  first (`material-symbols`). Follow aliases up to 8 deep. Respect per-icon and per-collection size and offset.
- Rasterise near the display size: a 256 px SVG scaled down looked too thin (iconify:38).
- Scan timing, size limit, no persistence: as section 7. Collections are cached until restart.

## 9. TypeScript hover expanded one level
Setting `expand_typescript_hovers` (default on), vtsls only, `.vue` files too (`crates/project/src/bolt_typescript_hover.rs`).
- After a normal `textDocument/hover`, send `workspace/executeCommand`: command `typescript.tsserverRequest`, arguments
  `"quickinfo"`, `{ file: <absolute path>, line, offset, verbosityLevel: 1 }` (1-based, offset in UTF-16 units).
- Replace the body of the **first** fenced code block with `body.displayString`; keep the documentation. On error, empty
  answer or another server, show the normal hover.
- Needs TypeScript >= 5.9. Level 1 expands the hovered declaration and leaves nested types as names.

## 10. Smaller items
| Item | Behaviour | Ref |
|---|---|---|
| Activity bar | 40 px column at the far left with the left panels' icons (Explorer, Search, Source Control), badges; not in the status bar | `crates/workspace/src/workspace.rs:9115` |
| Sidebar width | one width shared by all left panels, resizable | `crates/workspace/src/dock.rs:938` |
| Empty editor area | welcome page (Bolt logo, `Welcome to Bolt`) in every empty pane, restored and split ones included. With a project open only Get Started shows, without Clone Repository or recent projects: one click on those replaced the open project without asking | `crates/workspace/src/welcome.rs:456`, P:264 |
| Terminal buttons | "+" opens a terminal directly (no menu), then split menu, then zoom. Always visible, also unfocused; same on restored and split panes | `crates/terminal_view/src/terminal_panel.rs:134`, P:236 |
| Markdown preview toolbar | left: file path only. Right: search toggle; `Full Width Content` / `Limit Content Width`, saved in user settings (`limit_content_width`, limit 800 px) | `crates/zed/src/zed/bolt_markdown_preview_toolbar.rs`, P:511 |
| Cursor blink | 200 ms fade, off with Reduce Motion | `crates/editor/src/blink_manager.rs:5` |
| Vue `<script>` | base indent of one level kept: indent rule for `script_element`, and no on-type formatting for Vue. The buffer's own language setting must count, not only the injected TypeScript's | `crates/extension_host/src/extension_host.rs:2431`, P:206 |
| Colours | arrow, template `${}` and CSS captures separate from the generic ones; semantic tokens over syntax | P:330 |
| CLI and links | `bolt <path>`, `bolt://` | P:339 |

User defaults (`assets/settings/default.json`, marked `BOLT:`): Google Sans Mono 14 weight 450, system UI font 15, hard
tabs, line length 150, autosave on focus change, unified diff, VS Code base keymap, terminal 13 with a blinking bar
cursor, quit on last window closed, no Restricted Mode prompt, no extension suggestions, blame without avatars, left dock.
Keys: `cmd-ò` terminal, `cmd-k` toggle comment (stay on the line).

## 11. Reusable data files
| File | License | Note |
|---|---|---|
| `crates/project_panel/src/bolt_nesting_patterns.jsonc` | MIT (antfu) | ship `bolt_nesting_patterns.LICENSE`. README block verbatim: object members with `//` comments and trailing commas |
| `assets/icons/bundled_icon_themes/material_icon_theme/` (1.3.2) | Apache-2.0 | ship `LICENSE`; colour SVGs, must not be drawn as one-colour masks |
| `assets/icons/bolt/git_merge.svg` | ISC (Lucide) | P:49 |
| `assets/icons/bolt/cloud_upload.svg` | not recorded | take it again from Lucide |
| `crates/zed/resources/bolt-icon.svg` | ISC (Lucide) | `bolt-icon.LICENSE` |
| `assets/themes/bolt_dark/bolt_dark.json` | user's own | **[CHECK]** P:45 says origin unknown; syntax colours come from One Dark Pro 3.20.3 (P:402). Settle credit before MIT release. Keys follow Zed's theme schema |
| `notes/*.md` | user's own | behaviour notes; VS Code strings quoted there are MIT |

Do **not** take Zed's own icons, keymaps, default settings, tree-sitter queries or any `crates/` code. Take Vue and
TypeScript queries from their upstream projects.
