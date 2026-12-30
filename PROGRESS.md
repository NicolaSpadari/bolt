# Bolt: progress

## Decisions (2026-12-29)
- A port of Bolt with a cleanup: new code, but at the end Bolt's own features and the core of an IDE are all there (editing, tabs,
  search, languages, git, terminal). Only what nobody uses is left out, and better ideas win over Zed's. The interface stays as
  close to Bolt as possible and Bolt's own features stay, above all its Source Control panel.
- MIT. No code from Zed or Bolt's Zed parts. Tree-sitter queries come from the grammars (MIT) or are written here.
- Languages are compiled in. Extensions: decided later. **No AI features of any kind**: where Bolt only turns off what Zed has, here it
  doesn't exist. Dropped too: collaboration, debugger, REPL, remote, vim, telemetry,
  auto-update, multibuffer, commit graph, settings window, other themes.
- What Blood offers comes first, our own only where it falls short. Dialogs, menus and tooltips are `ui.kit` as it is, its slightly
  different colors accepted by the user; theme, code font and syntax colors stay Bolt's. Tabs, tree and finder are ours: the kit
  has no tab that closes, no tree, no palette.
- Interface: `pkg/ui`, Blood's native GPU kit, in place of GPUI; text and boxes are placed by hand. It asks macOS for
  80 to 120 Hz, so high refresh rate displays need nothing more. Not `rastreus/bloodkit`: a Metal graphics demo whose text is
  95 characters, without input fields, scrolling or IME. `pkg/ui` draws with Metal too.
- Saving over a file changed on disk follows Bolt: it asks when the date is newer and the content is not the same. VS Code wants another length
  too, and loses a change that keeps it. Enter never confirms an overwrite.
- Text: one contiguous buffer and a line index. Simpler than a piece table, and the parser reads it without a copy.
- Parsing: tree-sitter in C. Blood's own packages lack Vue and SCSS.
- Servers: the standard ones, never rewritten, so projects behave the same in other editors. `typescript-native-bridge`
  belongs to the projects: the editor needs nothing for it and does not touch it. TypeScript 7 (tsgo, tsrs) waits
  until the Vue tools support it.
- Frontend work comes first. **PHP is out for now**: grammar and server removed, `notes/servers.md` keeps what was learned.
- Linting is one engine for any language server that says how its "fix all" is called: the editor never names a linter. What only one wants
  is in `lint.blood` and in its folder of `servers`, to be deleted when it goes (Oxlint may replace ESLint one day). A project gets the
  linters it has in `node_modules`. Nothing native exists for this in Blood or in awesome-blood (looked on 2026-12-29).
- In a project with Tailwind, `.css` files get Tailwind's own CSS server: the usual one, but it knows `@theme` and `@apply`.
- What servers say is read on their threads: one answer of Tailwind (23,683 classes, 2.6 MB) took 13 to 25 ms of the window's. A word is asked about once,
  then picked from locally; a dash is part of it outside of code.
- JSON and YAML schemas come from schemastore.org, downloaded by the servers, as in VS Code.
- ESLint: modern flat config is the standard, both `useFlatConfig` flags stay unset (`notes/servers.md` 4.2), but for the two cases where
  the server guesses wrong, as in Bolt: 8.21 to 8.56 with a flat config, 9 with `.eslintrc`. Tried with 8.40, 8.57 and 9.39.
- `node_modules` is watched only where a folder or a file of it is open, as in Bolt: an install changes too much at once.
- Discard follows VS Code: restore from the index, trash only untracked files (`notes/features.md` 2.6).
- Repository: public, `NicolaSpadari/bolt`, personal account. `main` is this one, `bolt-rust` the fork of Zed it replaces (2026-12-30). Settings and
  sessions stay in folders named `bolt-blood`: those of the Rust app are named `bolt`, in another format.
- Open files follow VS Code: without changes they take the new text from disk, as an edit that can be undone; with changes they
  stay; a deleted file stays open, struck through.
- Every finished step is merged into `main`, fast-forward, and the next one starts there on its own branch.
- Git: `pkg/git` reads (the status of a large Nuxt project in 20 ms, the same answer as `git status` in 750 ms), the `git` command writes. It also tells what the package
  doesn't know: commits ahead and behind, renamed files, stashes, blame, history.
- Git's defects marked [CHECK] in `notes/features.md`: a force push also uses `--force-if-includes`, as VS Code; deleting a remote branch asks first;
  every new branch is made without following another; one commit at a time.
- BloodUI (looked at on 2026-12-29): no. It draws with the same `pkg/ui`, has fewer widgets than its kit, none of those we lack, and no license.
- **What shows at the start is what Bolt shows, and no more** (user): explorer, search, VS Code's git panel, a footer with few things. The rest is
  there for who calls it by key or by name, or turns it on in the settings.
- One panel per job: Source Control is Bolt's, Zed's git panel is not ported.
- File operations run on the thread of the explorer; deleting goes to the Trash through `/usr/bin/trash`.

- The theme is the user's own: no credit to give for now. The ESLint flags in the settings of a large Nuxt project are not our business (user).

- **Everything that can be clicked** has the hand as pointer, a hover state and a tooltip (user, 2026-12-29).
- No terminal over the whole window (user). Each half of a split terminal has its own tabs, as in Bolt.
- A name in `⌘P` that has the typed word comes before one that has its letters here and there (user).

## Phases

### 0. Prototype: done (2026-12-29)
- [x] Editing: several carets, `⌘D`, undo in steps, mouse, clipboard, save
- [x] Vue, TypeScript, TSX/JS, CSS, SCSS, HTML, JSON, YAML colors, languages inside languages, incremental
- [x] vue + vtsls: completion in script and template, problems underlined
- [x] Window in Bolt Dark with title bar, tabs, path, status bar

| Measure | Target | Result |
| --- | --- | --- |
| CPU per key, window open | under 8 ms | 0.77 ms (update 0.75, draw 0.02) |
| Key to frame, wait for the display included | | 10.0 ms median, 11.6 ms p99 |
| Key without a window, Vue files of 1,555 and 1,902 lines | | 0.36 and 0.72 ms median; worst 12.7 ms, once |
| First window | | 223 to 237 ms, without the system's animation |
| Memory without servers | under 150 MB | 99 MB |
| Completion | | sample 41 to 153 ms; a large Nuxt project 509 ms, first request of the session |

Apple Silicon at 120 Hz, one run each. Not compared with Bolt side by side.

Later, on a Vue file of 1,843 lines: 0.78 ms of CPU per key, 10.0 ms key to frame, 10.7 ms p99. Memory without servers 106 MB. Reading
git 20 ms and listing 2,109 files 14 ms on a large Nuxt project, on a thread.

### 1. Editor
- [x] Explorer with nesting and icons, activity bar, sidebar: mouse and keyboard, chains of folders, pinned parents, `⌘B`, `⌘⇧E`
- [x] Explorer: create, rename, delete to the Trash, copy, move, drag, on one or several files (`⌘` and `⇧` click, `⇧↑↓`, `⌘A`), taken back
  with `⌘Z`; context menu, git colors, problems
- [x] Tabs: click, close, reorder, preview, reopen closed, context menu; `⌘P`; command palette; go to line
- [x] Find and replace in the file, in VS Code's box over the text (user): case, whole words, patterns with groups, in the selection, keeping capitals,
  select all matches. Its keys (`⌥⌘C`, `W`, `R`, `L`, `P`) count while the keyboard is in it
- [x] Splits: `⌘\`, a button, or a tab dropped at a side; carets, scroll and find box for each pane; `⌘1` to `⌘8`, `⌃⌘←→`
- [x] Editing: comment toggle by language, JSX included, move, copy, delete and open lines, indent, automatic brackets, quotes and tags, brackets
  matched by the tree, carets above and below, every occurrence
- [x] Bolt's buttons around the text (`knobs.blood`): recent projects and the settings menu in the title bar, back and forward, new, split and zoom by the tabs,
  search, selections and editor controls by the path; in the status bar search, language servers with their state, position with what is selected
  (a click goes to a line), language (a click picks another)
- [x] New files (`⌘N`) and Save As (`⇧⌘S`); the selection grows and shrinks with the syntax tree (`⌃⇧⌘→`, `⌃⇧⌘←`); spaces and tabs show where they are selected
- [x] Folding by indentation: arrows in the gutter, `⌥⌘[` and `⌥⌘]`, fold and unfold all; kept in the session
- [x] Menu bar; `⌘O` for a file or a folder, `⌃R` recent projects, several windows (`⇧⌘N`), all of them back at the next start;
  welcome page
- [x] Images in a tab (PNG, JPEG, GIF, WebP, BMP, TIFF; a GIF moves while its window has the keyboard), larger and smaller with `⌘=`, `⌘-`, `⌘0` and `⌘` wheel, which on text change its
  size; messages that go away by themselves or with Dismiss
- [x] Unsaved changes: with autosave off, question on `⌘W`, `⌘Q` and the close button; file changed on disk; atomic save
- [x] File watcher: explorer, open tabs and language servers follow what changes outside
- [x] Session restore: panes, tabs, carets, scroll, sidebar, open folders; without a folder, the last project
- [x] Characters made with Option (`@ # [ ] { }` on an Italian keyboard) and accents: the window tells macOS where text is written
- [x] Settings and keymap files with VS Code's names, read again when they change; keys of two strokes, keys of the text, and the app's
  keys inside the fields too; bundled code font (Lilex, OFL)
- [x] Autosave when the keyboard leaves a file or the window; never over a file that changed on disk or was deleted
- [x] The window opens with the system's animation: the user prefers it to a first window under 200 ms, which is no target any more (2026-12-29)

### 2. Languages
- [x] Linting engine with ESLint: problems, fixes on `⌘S` and on autosave (`editor.codeActionsOnSave`), quick fixes on `⌘.`, fix all
- [x] Servers: Tailwind, CSS/SCSS, HTML, JSON, YAML, Stylelint; Tailwind and Stylelint only where the project has them. Completions with the color of
  a class, snippets with places to go through with Tab
- [x] Hover (problems, types opened one level as in Bolt, documentation), definition (`F12`, `⌘` click), references (`⇧F12`), rename
  (`F2`), back and forward (`⌃-`, `⌃⇧-`), menu of the text
- [x] Symbols of the file (`⇧⌘O`, `@`), each shown while going through the list, and of the project (`⌘T`, `#`); in the path bar the ones around
  the caret, a click on it lists them
- [x] Semantic colors over those of the syntax (`editor.semanticHighlighting.enabled`), by VS Code's default scopes
- [x] Problems panel (`⇧⌘M`; closed at the start, and its count in the status bar is off, `diagnostics.button`): files and problems with the worst first, filter by text and level, quick fix, copy;
  height kept in the session. `F8` and `⇧F8` go from one to the next and tell it
- [x] Signature help while typing a call, and on `⇧⌘Space`; formatting the file (`⇧⌥F`, whatever the keyboard writes there), the selection, and on saving
  (`editor.formatOnSave`, off; after the linter's fixes, as in VS Code); `editor.defaultFormatter` when more than one can
- [x] Servers started again when they stop, up to five times in three minutes; a command to restart them all
- [x] State of the servers in the status bar (`global_lsp_settings.button`, on as in Bolt), a click lists them and starts them again
- [x] More languages, colors only: Markdown with the code in it, shell, dotenv, TOML, Dockerfile, SVG and XML; PHP when the user wants it
- [x] Completion details: type and documentation in a box beside the menu, on by default as in Bolt; automatic imports, of components in a template
  too, undone with their word; the mouse on the menu
- [x] Vue 2.7: tried on a work project with the usual servers, no false errors, the members of `this` complete

### 3. Git, search, terminal
- [x] Source Control panel (`⌃⇧G`): groups, message, commit, amend, publish, sync, discard as VS Code, undo of the last commit; branches, merge, stashes,
  clone picked in the finder; project, branch, sync and web page in the status bar; passwords asked by macOS (`assets/git/askpass`)
- [x] Changes in a tab of their own, old lines in place, each staged, unstaged or taken back by itself; the same in the text with a click on its mark; marks
  beside the numbers (hollow when staged) and in the scrollbar; `⌥F5` from one to the next; conflicts with their three answers
- [x] Who wrote the line of the caret (`git.blame.editorDecoration.enabled`, on as in Bolt), history of a file, content of a stash
- [x] Sidebar search and replace (`⇧⌘F`, `⇧⌘H`): case, words, patterns, files to include and exclude, live results, replacing one, a file or all (after VS Code's question), taken back
  with `⌘Z`. On a project of 1,979 files 8,913 results in 37 ms, the first after 17
- [x] Terminal (`⌃\``, `⌘ò`): tabs, split, links, find, scrollback, macOS input methods. `pkg/ui/terminal` draws it: 1.4 MB more of program.
  `⇧⌘C` opens the project in another terminal (`terminal.external.osxExec`, for example `Termy`): the window of another application can't be put inside ours

### 4. The rest of Bolt
- [x] Translations in place of their keys (`i18n`), key and whole text in the hover; Iconify icons in place of their names (`iconify`)

### 5. What the user found using it, and the coverage of Bolt
- [x] The space bar writes, in the text and in the message of a commit
- [x] Carets as high as their text, that fade as Bolt's, in the fields too
- [x] The window redraws while its edge is dragged
- [x] Symbols of the prompts in the terminal, from a Nerd Font of the Mac; the italic of previews with its right weight
- [x] Pointers for text and for what can be clicked; hover on lists, path and completions
- [x] One language server started again or stopped by itself; About; the button for the preview of Markdown
- [x] The hover closes as soon as the pointer goes elsewhere, and doesn't open late; a button copies what is wrong
- [x] `⌘P` puts first the files with the word in their name
- [x] Editing: saving tidies (`files.trimTrailingWhitespace`, `files.insertFinalNewline`), `.editorconfig`, line endings kept, Enter in comments and lists, selections by words,
  lines and columns, selected text dragged, clipboard of lines and of several carets, tag pairs, the Mac's keys, `⌘L`, `⌃J`, `⌘U`, `⇧⌥A`, `⇧⌥I`
- [x] Servers in the text: uses of a symbol, unused code faded, colors (Tailwind too), a sign for the fixes, `⌘` click on addresses and paths, type definition, implementation
  (`⌘F12`), definition at the side, organize imports (`⇧⌥O`), inlay hints (off), words of the file, what the servers do and say, their log
- [x] Terminal: a bar with tabs for each half, menu, double click for another one, keys. Explorer: Bolt's menu and keys, scrollbars, files dragged to panes and terminals, from
  the Finder too
- [x] Git and lists: the branches as in Bolt, the commit over the author of a line, permalinks; footers, preview and ignored files in the finder, list of the tabs (`⌃⇥`),
  pinned tabs, Save All, earlier searches, preview of SVGs
- [x] Long lines on more rows (`editor.wordWrap`: always in Markdown, `⌥Z`), a scrollbar that goes away and marks carets and matches, the guide of the caret's block
- [x] Quitting takes 15 ms instead of up to a second: it waited for the caret to blink and for the watcher to wake
- [x] Menus as Bolt's, drawn by us (the kit's had no hover): others open at their side, what can't be done is grey, and so is what asks something of git while it works, as in VS Code
- [x] The page of the settings (`⌘,`); the project's `.zed/settings.json` and Prettier; tasks (`⇧⌘R`, `⌥⌘R`) with buttons beside scripts and tests
- [x] Unsaved text comes back after quitting, which asks nothing; recent projects open in this window (`⌘↩` in a new one); closed files reopen where they were
- [x] Explorer: files pasted from the Finder and dragged out, a copy is named at once, undo in the menu, Restore File. Terminals renamed and dragged. Read-only tabs, a column of blame
- [x] The projects hang from the name that was clicked, as in Bolt. `⇧⌘P`: reload (the app starts anew with its windows), project settings and tasks, close project; the commands
  used last come first
- [x] Tabs with changes have Bolt's bar: only the changes, against what, from one to the next, stage, restore, commit. Bolt's keys that had no equivalent
- [x] Bolt's icon the color of blood; GitHub's sign; completions colored by kind; `⌃Space` in a call shows what it takes too; Helm's templates keep their colors
- Beside Bolt on a large Nuxt project, same files, after two minutes: 71 MB against 210 for the editor alone, window in 0.35 s against 0.45, quitting in 0.1 s against 0.25

## Known limits
The user's rule: a limit that Bolt and Zed have too is fine, any other is to be fixed. Look it up in Bolt's source before writing it here.

The same in Bolt:
- Emmet is not there: Tailwind's server has it, turned off by default.
- While a project loads, the first completions, hovers and definitions are empty or incomplete.
- Folding looks at the indentation: comments and imports don't fold as one, and `<script>` without indentation doesn't fold.
- Files that are neither text nor images do not open.
- Moving a line does not fix its indentation.
- SQL has no colors, and staging goes by whole changes: those that the selections touch.

Of our own, not compared with Bolt:
- Unsaved text is written when the window loses the keyboard and on quitting: a crash loses what came after. Undo doesn't go back past a restart.
- Quitting saves without the linter's fixes, as VS Code.
- A project that names its formatters but not `format_on_save` changes nothing on saving, as in Bolt: there it is off by default.
- `.zed` in subfolders, Prettier's options in it and `lsp.*.initialization_options` are not read. An `external` formatter runs without asking, as in Bolt.
- Changes: "Uncommitted" is read-only and stages only the whole file. No view side by side.
- Tasks: `allow_concurrent_runs` is ignored, no tasks for all projects, no tests of mocha, jasmine, node or bun.
- CSS is formatted by its server; Bolt uses Prettier, the project's or its own, and the results differ a little.
- In the preview of Markdown images inside a table show only their alternative text, `data:` images are links, an image never shares a line with words.
- `⌘P` doesn't list linked files; the search looks into linked folders outside of the project once they are open in the explorer, ignored ones too.
- The cursor of the terminal blinks every 530 ms and rests after a minute: it is how the package does it.
- Words that differ are told in changes of up to five lines, as in Bolt, but not above 5,000 bytes a side.
- Releases are signed with an Apple Development certificate (`BOLT_SIGN`) but not notarized: macOS blocks the first launch until the quarantine is removed.

Chosen, most of them as VS Code:
- Amending with nothing staged takes all the changes.
- The problems are those of the files shown since the start: servers check a file when it is first on screen. The filter knows text and `!`, not
  the patterns and `@source:` of VS Code.
- A completion is taken with Enter, Tab or a click, not by typing a character such as `(` or `.`, which in VS Code takes it too.
- References open in a list to pick from. `⌘2` with one pane does nothing: a pane without tabs exists only when nothing is open.
- Split up, down and left have no keys: VS Code uses `⌘K` first, which here toggles comments.
- Renaming an imported name where it is used changes that file only, with `as`: it is TypeScript's default.

## To try in the future
- [ ] A faster terminal: on a large Nuxt project the prompt is ready after 1.56 s, and 1.05 s of it is nvm (measured outside of the app on 2026-12-29; an empty zsh takes 0.04 s).
  - **fnm** in place of the `nvm` plugin in `~/.zshrc`: 0.53 s, reads the same `.nvmrc`. Node 24.21.0, 24.19.0, 24.15.0 and 22 and the global packages have to be
    installed again; `~/.nvm` stays until it is sure. The app already looks for fnm's Node.
  - **Vite+** (`vp env`): reads `.nvmrc` too and costs nothing at the start in theory, not measured. It takes over npm and pnpm as well: only if the projects move to it.
    `node.blood` doesn't look in its folder.
  - **blood-zsh**: faster suggestions and colors while typing, not a faster start. Too new on 2026-12-29.
  - The other 0.5 s are mostly oh-my-zsh (`compinit`) and Spaceship.
- [ ] TypeScript 7 inside the editor, once Vue's content mapper is out of alpha, and bloody-tsc beside it: measures in `notes/servers.md`.
