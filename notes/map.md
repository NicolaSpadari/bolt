# Map of the source

| File | Role |
| --- | --- |
| `main.blood`, `desk.blood`, `native/menu.m` | Loop and effects; the windows and the menu bar; what macOS needs in Objective-C |
| `web.blood`, `native/svg.m` | Images from the web for the pages; SVGs drawn by macOS |
| `notes/coverage.md`, `notes/agents.md` | What Bolt does and we don't yet; the rules for agents that work in parallel |
| `native/feel.m` | Symbols of the prompts, the italic, redrawing while the window is resized, the About panel |
| `native/cwd.c` | The folder where a shell is |
| `native/smoothing.c` | Text as thick as in the other Mac apps |
| `app.blood` | State, input, saving, completion menu |
| `panes.blood`, `grid.blood` | Panes and the tabs they show; how they share the space |
| `tabs.blood`, `side.blood`, `commands.blood` | Tabs; explorer actions; commands, keys and menus |
| `finder.blood` | The list of `⌘P`, commands and lines |
| `saving`, `editorconfig`, `lines`, `selecting`, `clip`, `strides`, `twins` | Saving, Enter, the mouse, the clipboard, keys of the Mac, tag pairs |
| `wrap`, `wrapping`, `bar`, `bar_view` | Long lines on more rows; the scrollbar |
| `traces`, `inlays`, `reach`, `words`, `traces_view` | What the servers add to the text, `⌘` click, words of the file |
| `picker`, `picker_view`, `byline`, `explorer`, `native/drop.m` | Buttons and drawing of the finder; the commit over an author; the explorer's menu, keys and drops |
| `menus.blood`, `menus_view.blood` | The menus over the window: lines, menus at their side, what is off |
| `prefs`, `prefs_page`, `prefs_view`, `jsonc` | The page of the settings: its table, its mouse and keys, its drawing; one key changed in a JSON with comments |
| `zed_settings.blood`, `servers/format` | The project's `.zed/settings.json`; the project's Prettier and external commands |
| `tasks.blood`, `runs.blood` | Reading and filling tasks; their list, buttons and tabs |
| `blame.blood`, `guess.blood`, `native/frame.m` | The column of who wrote what; the language of a new text; place and full screen of the window |
| `diffs`, `habits`, `walks` | The bar of the tabs with changes; the order of the palette; brackets, syntax nodes and parts of the window by key |
| `knobs.blood` | The buttons around the text: what each does and where it is |
| `view.blood`, `panels.blood`, `theme.blood` | Drawing the text and what is around it, Zed theme files |
| `fileops.blood`, `zoom.blood` | What the explorer does to files, and taking it back; images and code larger and smaller |
| `tree.blood`, `scout.blood` | Explorer; reading folders, nesting and icons on a thread |
| `watcher.blood` | What changes on disk, on a thread |
| `text.blood`, `doc.blood`, `edit.blood` | Bytes and line index; carets, edits, undo; lines, comments, pairs |
| `settings.blood`, `session.blood`, `restore.blood` | Settings and keys; what a project looked like when it was left |
| `fold.blood`, `folding.blood` | What can fold and what is hidden; folding in the panes |
| `find.blood`, `find_view.blood`, `editing.blood` | Patterns, search and replace in a file; the box that floats over the text; commands on the text |
| `search.blood`, `hunt.blood`, `hunt_view.blood` | Searching the project on a thread; the Search panel, replacing; its drawing |
| `syntax.blood`, `native/shim.c` | tree-sitter: languages inside languages, colors |
| `semantic.blood`, `coloring.blood` | Colors from the servers: numbers to places, following edits; when they are asked |
| `linting.blood`, `lint.blood` | Problems, fixes on saving, quick fixes; which linter for which project, and what only it wants |
| `joint.blood` | Undoing a change made to several files |
| `symbols.blood`, `hover.blood` | Hover, definition, references, going back, renaming; Markdown laid out in lines |
| `problems.blood` | The panel of the problems, going from one to the next |
| `repo.blood`, `assets/git/askpass` | Git on threads: `pkg/git` reads, the `git` command writes; asking for passwords |
| `source.blood`, `branches.blood`, `source_view.blood` | Source Control and git in the status bar; branches, stashes and names picked in the finder; their drawing |
| `match.blood`, `match_view.blood` | What changed in a text, conflicts, who wrote a line; their drawing |
| `swap.blood` | What shows in place of a piece of a line, and the only way between columns of the text and on screen |
| `label.blood`, `iconify.blood` | Translations: their files, calls, plurals; Iconify: collections, names, drawing |
| `labels.blood`, `clerk.blood`, `label_view.blood` | Both in the panes: when a text is read, lines with a caret, hover; the thread that reads; the drawing |
| `pad.blood` | A small text that wraps: the message of a commit |
| `terminal.blood`, `terminal_view.blood`, `shells.blood` | Terminals and which keys are theirs; drawing them; the shells and what they say |
| `page.blood`, `preview.blood`, `page_view.blood` | The page of a Markdown text: its blocks laid out; its tab, scrolling with the text; its drawing |
| `outline.blood` | Symbols of the file and of the project, the path bar |
| `details.blood` | The box beside the completions, accepting one, its imports |
| `hints.blood` | Signature help: what a call takes, above the line |
| `formatting.blood` | Formatting by hand and on saving |
| `snippet.blood`, `filling.blood` | Reading a snippet; going through its places |
| `lsp.blood`, `servers.blood` | Language server protocol; which server for which file |
| `links.blood`, `node.blood` | What the Finder, the Dock and links ask to open; where Node is |
| `script/bundle`, `script/app-icon.m`, `script/bolt` | The `.app`, its icon, the command |
| `probe.blood`, `bench.blood` | Trials and pictures of the app, with or without a window; the cost of a key |
| `program.blood`, `mail.blood` | Child processes on threads; waking the window |
