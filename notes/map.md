# Map of the source

`src` is split by area. Folders are only for people: Blood knows a file by its `namespace`, not by where it is. Names are unique, so the notes
call files by name alone. Tests are beside their file, in `*_tests.blood`.

## `src/app`: the window and what is around the text

| File | Role |
| --- | --- |
| `main`, `desk`, `native/menu.m` | Loop and effects; the windows and the menu bar; what macOS needs in Objective-C |
| `app` | State, input, saving, completion menu |
| `commands` | Commands, keys and menus |
| `menus`, `menus_view` | The menus over the window: lines, menus at their side, what is off |
| `panes`, `grid`, `tabs` | Panes and the tabs they show; how they share the space |
| `view`, `panels`, `theme` | Drawing the text and what is around it, Zed theme files |
| `knobs` | The buttons around the text: what each does and where it is |
| `session`, `restore` | What a project looked like when it was left |
| `links`, `node` | What the Finder, the Dock and links ask to open; where Node is |
| `program`, `mail` | Child processes on threads; waking the window |
| `zoom` | Images and code larger and smaller |
| `native/pace.m` | One picture for each turn of the screen, without waiting for it |
| `native/feel.m`, `native/frame.m`, `native/smoothing.c` | Symbols of the prompts, the italic, redrawing during a resize, About; place and full screen of the window; text as thick as in the other Mac apps |

## `src/editor`: the text

| File | Role |
| --- | --- |
| `text`, `doc`, `edit`, `editing` | Bytes and line index; carets, edits, undo; lines, comments, pairs; commands on the text |
| `saving`, `editorconfig` | Saving and what it tidies |
| `lines`, `selecting`, `clip`, `strides`, `twins`, `walks` | Enter, the mouse, the clipboard, keys of the Mac, tag pairs, brackets and syntax nodes |
| `wrap`, `wrapping`, `bar`, `bar_view` | Long lines on more rows; the scrollbar |
| `fold`, `folding` | What can fold and what is hidden; folding in the panes |
| `find`, `find_view` | Patterns, search and replace in a file; the box that floats over the text |
| `swap` | What shows in place of a piece of a line, and the only way between columns of the text and on screen |
| `pad` | A small text that wraps: the message of a commit |

## `src/languages`: colors and language servers

| File | Role |
| --- | --- |
| `syntax`, `native/shim.c` | tree-sitter: languages inside languages, colors |
| `semantic`, `coloring` | Colors from the servers: numbers to places, following edits; when they are asked |
| `lsp`, `servers` | Language server protocol; which server for which file |
| `linting`, `lint`, `problems` | Problems, fixes on saving, quick fixes; which linter for which project; the panel of the problems |
| `symbols`, `hover`, `outline` | Hover, definition, references, going back, renaming; Markdown laid out in lines; symbols of the file and of the project, the path bar |
| `details`, `hints`, `snippet`, `filling` | The box beside the completions and its imports; signature help; reading a snippet and going through its places |
| `traces`, `inlays`, `reach`, `words`, `traces_view` | What the servers add to the text, `⌘` click, words of the file |
| `formatting`, `servers/format` | Formatting by hand and on saving; the project's Prettier and external commands |
| `joint` | Undoing a change made to several files |
| `guess` | The language of a new text |

## The other folders

| File | Role |
| --- | --- |
| **`src/git`** | |
| `repo`, `assets/git/askpass` | Git on threads: `pkg/git` reads, the `git` command writes; asking for passwords |
| `source`, `branches`, `source_view` | Source Control and git in the status bar; branches, stashes and names picked in the finder; their drawing |
| `match`, `match_view`, `diffs` | What changed in a text, conflicts; their drawing; the bar of the tabs with changes |
| `blame`, `byline`, `byline_view` | The column of who wrote what; the commit over an author |
| **`src/search`** | |
| `search`, `hunt`, `hunt_view` | Searching the project on a thread; the Search panel, replacing; its drawing |
| `finder`, `picker`, `picker_view`, `habits` | The list of `⌘P`, commands and lines; its buttons and drawing; the order of the palette |
| **`src/explorer`** | |
| `explorer`, `side`, `native/drop.m` | The explorer's menu, keys, actions and drops |
| `tree`, `scout`, `watcher` | What is open and picked; reading folders, nesting and icons on a thread; what changes on disk |
| `fileops` | What the explorer does to files, and taking it back |
| **`src/terminal`** | |
| `terminal`, `terminal_view`, `shells`, `native/cwd.c` | Terminals and which keys are theirs; drawing them; the shells, what they say and the folder they are in |
| `tasks`, `runs` | Reading and filling tasks; their list, buttons and tabs |
| **`src/settings`** | |
| `settings`, `zed_settings`, `jsonc` | Settings and keys; the project's `.zed/settings.json`; one key changed in a JSON with comments |
| `prefs`, `prefs_page`, `prefs_view` | The page of the settings: its table, its mouse and keys, its drawing |
| **`src/labels`** | |
| `label`, `labels`, `clerk`, `label_view` | Translations: their files, calls, plurals; when a text is read, lines with a caret, hover; the thread that reads; the drawing |
| `iconify` | Iconify: collections, names, drawing |
| **`src/preview`** | |
| `page`, `preview`, `page_view` | The page of a Markdown text: its blocks laid out; its tab, scrolling with the text; its drawing |
| `web`, `native/svg.m` | Images from the web for the pages; SVGs drawn by macOS |
| **`src/tools`** | |
| `probe`, `bench` | Trials and pictures of the app, with or without a window; the cost of a key |

`script/bundle`, `script/app-icon.m` and `script/bolt` make the `.app`, its icon and the command. `notes/coverage.md` has what the first Bolt does and we
don't yet, `notes/agents.md` the rules for agents that work in parallel.
