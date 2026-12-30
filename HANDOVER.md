## Handover Context

### Project
**Bolt**: ~/Projects/bolt, a new IDE written in Blood for the user's frontend work
(Vue, Nuxt, TypeScript). It ports the first Bolt, their Zed fork on the branch `bolt-rust` of this repository, with a cleanup. In these notes
"Bolt", as what to compare with, is that one. macOS, Apple Silicon.
Branch: `main` | Remote: `github.com/NicolaSpadari/bolt`, **public**: no names of work projects, no private data | License: MIT
Language: Blood 0.0.27 (pinned) | Interface: `pkg/ui` | Parser: tree-sitter (C) | Servers: Node, in `servers/`

### Start here
1. Load the `blood` and `keep-it-simple` skills. Read `AGENTS.md`, `PROGRESS.md`, then the note of the feature at hand.
2. If `vendor/` or `servers/node_modules/` are missing: `./script/vendor && (cd servers && npm ci)`.
3. `blood check && blood test` must be green (all tests) before you change anything.
4. `blood build bolt.main -o dist/bolt && ./dist/bolt servers/sample servers/sample/App.vue` to see it.

### Current state (2026-12-29)
- The features are there: editor, languages, git, search, terminal, labels and icons, Markdown, the app. What lacks is much of Bolt's default behavior and finish:
  the user found it by using the app, a census of Bolt's source wrote it down in `notes/coverage.md`.
- `main` is pushed and holds all that is finished; `dist/Bolt.app` is made from it (`script/bundle`). The user opens the copy in
  `/Applications` for real work: after a bundle, `ditto "dist/Bolt.app" "/Applications/Bolt.app"`.
- The census and a sweep of comforts are done. What is left, and what waits for the user, is in `notes/coverage.md`; `notes/agents.md` has the rules for agents that work in parallel.
- `blood lint` gives a few `silent_catch` and `empty_catch` warnings, all wanted: no git repository means no colors, a missing settings file
  means the defaults, a broken session or image is not used.
- The branches `bolt-rust` and `zed-main` hold the Rust version and plain Zed: their history is unrelated, never merge them here. Settings of the Rust app are in
  `~/.config/bolt`, in Zed's format: this one keeps to `~/.config/bolt-blood`.

### How it works
```
event -> App.take -> update -> settle: edits to servers, tree-sitter, colors, brackets, find -> view.draw
threads (servers, scout, watcher) -> mail (channel + one byte on a pipe) -> window wakes -> servers.hear -> redraw
```
- `a.files` are the open files (text, tree, problems), `a.panes` what shows them: a `Tab` holds the file's index, its carets, scroll and
  colors. The carets in use are in `Doc`: `App.park` puts them back in their tab, `App.load` takes the next ones. `App.here()` is the
  file with the keyboard. `App.frame_of(p)` measures a pane, drawing uses it `from_corner`.
- All state is in one `App`, spread over the files of the namespace `bolt.app` (see the map in `notes/map.md`); drawing is in `view` and
  `panels` (`bolt.view`). `App.take` decides who gets an event: question, menu, finder, names being typed, hover, lines between panes,
  find box, keys (`App.stroke`), tabs, sidebar, text.
- `update` does not touch files (except a language's color queries, the first time) or the clipboard: it leaves `Effect`s to the loop in `main.blood`, and `asks` to the scout's thread.
- `commands.blood` is the one table of names, keys and actions, for keyboard, palette and menus. A new command goes there,
  with VS Code's name in `IDS`; the user's keys come before ours (`App.stroke`), and `App.field_keys` gives them to the fields.
- Text changes only through `Doc.splice`, called by `Doc.replace` (what each caret types or deletes) and `Doc.apply` (a list of
  `Patch`es as one step, `edit.blood`). It leaves a `Splice`, which the parser and the servers consume. `App.flush` sends the edits
  before any request, so a request always describes the text the server has.
- `App.place` says the language at the caret and which carets stand in a string or a comment, from the colors on screen.
- `syntax.blood` keeps one tree per embedded language. After an edit only the touched ones are parsed again. A test makes 400
  random edits and compares with a fresh parse: keep it.
- `find.blood` searches with `pkg/regex`. `finder.blood` lists for `⌘P`, `>` and `:`.
- `scout.blood`, on its thread: reads folders (labels, icons, nesting already decided), lists the project's files, reads git, moves and
  deletes files. It answers with `News`. `tree.blood` keeps what is open and picked.
- `watcher.blood` posts `News.Changed`; `App.changed` tells tree, git, servers and tabs (`App.recheck`).
- Quitting: `App.leave(.Quit)` leaves `Effect.Away`; `main` writes the session with the unsaved texts (`Session.drafts`) and asks only if that fails. `Work.close` waits only for what
  writes files, `Meter.end` ends the process. A turn that must follow at once needs `r.wake_now()`: otherwise the loop sleeps until the caret blinks.
- `Effect.Move` opens a project in this window, `Effect.Folder` in another. What holds images must be in `App.images`.
- Menus: `menus.blood`. `App.is_off` greys a line, `App.nested` gives what opens at its side, `App.git_busy` and `acts_on_git` what waits for git. An `overlay` box takes the mouse from
  the root: it needs an `on_input` of its own, whose places count from the box.
- Settings: `zed_settings.blood` has the project's. Ask `App.rules` and `App.steps`, never `a.settings`, for what depends on a file. A new setting needs a row in `prefs.TABLE` and a line in
  `prefs.value`: a test fails without. The page is a `File` with path `settings:`. `Effect.Set(key, json)` writes one, with `/` between nested names.
- Changes: `App.diff_bar` is the one list of the bar, `App.base_of(p)` says what a tab compares (0 HEAD, 1 index, 2 staged). `Folds.away` are lines hidden by no fold.
- `Effect.Restart` quits and `Menus.restart` starts the app again once this process is gone. `habits.blood` orders the palette.
- After a node of `ui.kit` in a `v.stack`, later paints of that stack are lost: draw the node last.
- Tasks: the scout answers `Ask.Tasks` with a `Kit` for each folder; `runnables.scm` of each language says what has a button. A `Term` with `run` is a task.
- `native/drop.m` also starts drags out and reads files copied elsewhere. `Focus.Shell` is the field over a terminal's tab. `App.blame_w` is part of `Frame.gutter`.
- The theme's `element.hover` can't be told from the background of the title bar and of the text: use `HOT` of `view.blood`.
- Leaving and saving: `App.leave` asks (`Ask`), `App.answer` turns the answer into an effect, `App.save` goes on with its `Next`.
- Buttons around the text: add them to `App.knobs`, which gives their place, their command and their state to drawing, clicks and tooltips. A text never saved has the
  path `untitled:NAME` (`File.is_new`): it is skipped like a ghost, and saving it asks for a name (`Effect.SaveAs`, `App.save_to`).
- The space bar comes as `Key { Space }`, never as `Text`: whoever takes text must take that key too.
- Text expanders (Espanso) send words as a press of the space bar that carries them: `native/feel.m` takes those events from the queue before `pkg/ui`, which goes by
  the key, and hands their text over as an input method does. Tried with made-up events only.
- The system resizes a window in a loop of its own, where ours stands still: `native/feel.m` takes the press on the edge first and sets the frame itself.
- `App.cursor` says the pointer for what is under it (`App.px`, `App.py`); over the kit's fields it must say `Default`. Fields get their style from `view.field`.
- `Doc.text` always has `\n`: to the disk goes `Doc.raw()`, never `text.bytes`. Saving tidies (`saving.blood`, `editorconfig.blood`), then the linter fixes, then the formatter,
  in one undo step (`App.one_step`).
- The mouse: `selecting.blood` (`App.pull`, `next_pull` for the text that comes while it is still). Clipboard `clip.blood`, Enter `lines.blood`, keys of the Mac `strides.blood`,
  tag pairs `twins.blood`.
- Long lines: `wrap.blood` says where they break, `wrapping.blood` for the panes. `App.col_of` is the column on the unbroken line: to draw pass it through `App.offset` or
  `Wraps.pieces` (`span` does). A line's height is `App.line_h`, a height to a line `App.row_at`. Whoever changes `File.tags.swaps` adds one to `tags.stamp`.
- `traces.blood` uses of a symbol, sign of the fixes, faded code; `inlays.blood` colors and hints, which are swaps that stand before their bytes (`Look.added()`);
  `reach.blood` `⌘` click; `words.blood`. Styles of the text stay under 84: +84 after an icon, +168 (`semantic.FADED`) faded.
- Terminals: `a.terms.panes[p].terms[i]` is tab `i` of half `p`, laid out by `terms.grid`. `App.edges` lists the editor's lines first, then theirs.
- `explorer.blood` menu, keys, scrollbars and drops of the explorer. `native/drop.m` hangs on the class `UiMetalView` of `pkg/ui`: check it when Blood moves.
- The finder: `picker.blood` (`App.presses` is the one list of its buttons, `do_deed` what they do), `picker_view.blood` draws it. The commit over an author is `byline.blood`.
- Keyboard focus: `App.focus()` says where it should be, `main.blood` moves it there when it changes, `view.focus_id` gives the node.
- The vue server asks TypeScript questions through us: `Forward` goes to vtsls, `Relayed` goes back. Always answer.
- Programs have numbers that are never used twice (`Links.ids`), servers keep their place in `a.servers`: a server that stops is made anew
  in the same place (`revive`), and `settle` opens its files again.
- What the explorer does to files goes through `App.do_ops`, as one step; `scout.perform` answers with the operations that take it back,
  `App.note_op` keeps them for `⌘Z`.
- Saving can wait: `App.fix` asks the linters, `App.saves` holds the files that wait, `Effect.Finish` writes them when the fixes are in or
  3 s have passed, and goes on with its `Next`. A server tells problems when asked (`pull_at`), 250 ms after the last key.
- What a server says is framed and parsed on its thread (`Inbox` in `lsp.blood`), completions taken apart there too: they can be megabytes.
- `servers.attach` says which servers a language gets. Tailwind and the linters are looked for once per folder and language
  (`lint.version`). The CSS, HTML and JSON servers offer completions only to who declares snippets.
- `Menu`: one question per word (`App.token_start`, dashes included outside of code), `left` answers to come; older questions are cancelled.
- `details.blood`: the picked completion is asked about once (`Item.asked`, `known`), and the question is cancelled when the pick changes. An
  import that isn't known yet when its word is accepted comes later (`Adding`), unless the text before it has changed. `Doc.fuse` makes one step of both.
- Git: three threads (`Keeper`): `App.reads` for the state and the sides of a file, `App.acts` for what changes something, `App.studies` for blame and history.
  `App.want_source` reads once at a time; an act brings the state after it with itself (`Acted`), and a reading that was under way is dropped (`void`).
  What git wants to know first comes back as `Report.doubt` and is asked with `Ask.Git`.
- `App.view` says what the sidebar shows, `Seat.Git` that the keyboard is in the message. Panels are placed by one function (`App.plan`) for drawing and for clicks.
- A tab with changes is the same `File` with `Tab.diff`, named `diff:PATH`; a text that only git has is a locked `File` named `git:OLD|NEW:PATH` (`ghost`,
  `unghost`): anything that touches the disk or the servers skips it (`File.is_ghost`). Old lines are rows of `Folds.gaps`: use `Folds.row` and `Folds.line`.
- Search: `search.blood` is the engine (a thread, and a pool given by `main`), `hunt.blood` the panel. Results come in batches with the number of their search.
  Replacing goes through `App.change_files`; an edit that carries `was` is left out when the text has changed since.
- Terminal: `shells.blood` holds the processes, `terminal.blood` the tabs; the loop waits on each shell with `sh.fd` and reads for 8 ms per turn. The system gives 1 KB at a time and
  every wake of `sh.fd` draws the window: `Shells.more` waits up to 1 ms for the next KB, and `App.tick_shells` shows the output every 16 ms at most. Each event draws too:
  `native/pace.m` leaves out the pictures the screen has no turn for and has the last one drawn again. Without it the thread waits for the screen at every picture and terminals lag;
  with `displaySyncEnabled` off the text tears while it scrolls. Both are seen only in a real window: measure `presentedTime`, in the text and in a terminal. While a shell has
  the keyboard `Cmd.past_shell` says which keys stay ours. `App.writing_at` tells macOS where text goes: without it Option makes no characters.
- Columns on screen are asked of `App.col_of`, `App.at_col`, `App.under` and `App.cells`, never of `Doc`: they know the labels and the icons
  (`File.tags.swaps`), and which lines show them. `Doc.col_of` is the column in the text. While the mouse button is down no line changes
  (`Labels.held`): the text would move under the pointer.
- `clerk.blood` reads a text 150 ms after its last edit; meanwhile the swaps follow the edits. Its icons are pixels at twice the font size, the window
  has images only of those near the screen (`App.hang`): it has room for 256.
- `hints.blood` signature help, `formatting.blood`, `semantic.blood` and `coloring.blood` colors of the servers: they follow the edits until new ones come.
- A Markdown preview is a `Tab.page` named `preview:PATH`: `page.blood` lays it out, `preview.blood` scrolls it with its text; `App.on_page` keeps the text's
  commands away. `App.follow_pages` must run before `refresh`.
- `follow:PATH` is the preview that follows the active file; `App.follow_active` runs first in `settle`, because it can remove a file and shift the indices.
- `pkg/ui` turns negative margins into zero: place images with `view.hung`. `App.next_fetch` hands out images of the web, `Fetched` brings them, `scout.show` decodes them.
- Files out of the project (`App.followed`) are looked at every 500 ms on the watcher's thread: `pkg/watch` only follows whole trees.
- `App.format_sign` is what `⇧⌥F` writes on this keyboard: with macOS writing the text, keys with Option come as characters.
- Opening from outside hangs on the name of a class of `pkg/ui` (`UiAppDelegate`, in `native/menu.m`): check it when Blood moves.
- `outline.blood`: symbols are asked with the problems, 250 ms after the last key, to the server with the fewest languages.
- The watcher ignores `node_modules` until a folder or a file of it is open (`App.near`); `Tree.links` and `File.real` lead from a link to
  what changes. `std.sys.Fs.stat` does not follow links: use `File.place`, or resolve first.
- `App.seat` says where the keyboard is when no field has it: text, sidebar or panel. `App.arrival` says what to do once a `Goto` has arrived.
- The panel (`problems.blood`) takes its room from `App.area`, under the panes, and the terminals share it. A kit field keeps
  the click that enters it, so our side learns of it from its first change.
- `servers/eslint/server.js` is built by `script/eslint-server` and is in the repository.
- `native/smoothing.c` takes the place of a CoreGraphics function that `pkg/ui` calls to turn font smoothing off. If text looks thin
  after moving Blood, look there first.
- Questions about names go to every server that can answer; `App.token` numbers them, so late answers to an old one are dropped.
  `App.change_files` makes the edits of a server: in open files as edits, in the others on disk, on the scout's thread.
- A change to several files is a `Joint` (`joint.blood`): its steps carry its number, `⌘Z` asks as VS Code does, closed files are swapped back
  on the scout's thread only if none has changed.
- The keyboard is sent where `Desk.focus` says after every turn, also when an answer of a server moved it (`Desk.given`).
- A hover is read (`read_hover`), measured by the window in `main.blood`, then broken into lines (`lay_hover`).
- Lines on screen are not lines of the text: `Tab.folds.hidden` says which don't show, `App.line_y` and `fold.line_at` go back and forth.
  `App.uncover`, in `settle`, opens whatever a caret went into.
- All windows live in one process: `Desk` (`desk.blood`) holds an `App` for each, `main.blood` a `Work` (servers, threads, mail) for each,
  in the same order. `Msg.In` says which window an event is for; every other message is for the one with the keyboard.
- `native/menu.m` has what `pkg/ui` lacks: our menus, the open panel, raising a window. A choice waits there, one byte on a pipe wakes
  the loop, `heed` takes it. The keys show in the menus only while one is open: otherwise macOS would take them from the fields.
- `main.blood` reads settings and keys at the start and on `Effect.Configure` (focus back, or our own save). `App.remember` and
  `App.restore` make and use the session; tests turn `settings.autosave` off.

### Decisions made
The full list with reasons is in `PROGRESS.md`. Do not reopen these:
- At the end Bolt's own features and the core of an IDE must all be there. Drop only what the user does not use.
- **Blood first**: look at what `std`, `pkg/ui`, `ui.kit` and the packages offer before writing anything. If it works, use it even when its
  colors differ a little; what must stay Bolt's is theme, code font and syntax colors. Write our own only when it is missing or
  falls short: then behavior from VS Code or Zed, look from Bolt.
- **No AI features of any kind.** What Bolt turns off of Zed's doesn't exist here.
- **Minimal by default**: at the start only what Bolt shows. Check `notes/ui.md` 8 and Bolt's default settings before adding anything visible.
- One panel per job: Source Control is Bolt's, not Zed's.
- Languages are compiled in; extensions are decided later. Frontend first, **PHP is out for now**.
- Standard language servers, never rewritten; `typescript-native-bridge` stays the projects' business. TypeScript 7 waits for Vue.
- ESLint: both `useFlatConfig` flags unset, unless the project sets them. Discard: as VS Code (exact rule and texts in `notes/features.md` 2.6).
- MIT: read Zed and Bolt for behavior and measures, never copy or translate their code.

### Next steps
1. What the user finds in the new version: much of it was never tried in a real window (see below).
2. Nothing waits for the user. Small comforts are done at once, new features are proposed first; `notes/coverage.md` has what was decided.
3. What they say of one place usually holds for the others: look for its kin.

The window opens with the system's animation, as the user wants: its speed is no target any more.

### Open issues
- On 2026-12-29 one full run of the tests failed 13 of them, with the machine at load 20; the runs after it passed. The cause was not found. The ones with language
  servers depend on how busy the machine is: run them again alone before suspecting the code.
- Limits: the user accepts the ones that Bolt and Zed have too, the others are to be fixed.
- Leaving waits for nothing: servers are killed.
- One key in about 1,000 takes 12 to 18 ms: the system makes the thread wait. The same keys on the same text are slow in one run and not in the next, and in the slow ones
  the thread worked less than 3 ms (`dist/bench` and the probe tell both). It has the highest priority already. The first text of a language costs 10 to 25 ms more, once.
- Asked to the user, no answer yet: how it feels to resize the window by its edge (tried only with made-up events), the About panel, the buttons in the title bar.
- Of the new things never tried in a real window: files from the Finder, Quick Look, `⌃⇥` let go, `⌃1` to `⌃9` and `⌃↑↓` (Mission Control may take them), `⌥Z`, `⇧⌥O`, `⇧⌥A`, `⇧⌥I`,
  `⌥⌘S` on the Italian keyboard, the pointer that hides while typing, selected text dragged out of the window.
- `files_tests.undo stops where something is in the way` failed once in a full run and not in the next: it uses the real Trash. Not explained.
- Stylelint told a false syntax error in the script of a `.vue`, in a project without its configuration. `dist/bench` stops on very short files.
- Never tried in the window, of the last things: files dragged out to the Finder and pasted from it, place and full screen of the window after a restart, a real `pnpm` script from its button,
  `⇧⌘R`, `⌥⌘R` and `⌥⌘,` on the Italian keyboard.
- Never tried in the window: the buttons in the title bar, the panel of Save As, real `⌘` keys with the menu bar (the probe's keys don't go through it), the open panel, dragging a tab to
  its drop, reordering tabs, pasting files, replacing a file that exists, the edge of the
  sidebar, `⌥⌘` and `⌃` keys, input methods. The user has an Italian keyboard: `[`, `]` and `/` need other keys there.
- Speed was not compared with Bolt side by side.
- Not tried: Stylelint on `.vue`, Tailwind's completions on a large Nuxt project.
- Waiting for the user to try: `@ # [ ] { }` and `⇧⌥F` on the Italian keyboard, Termy with `⇧⌘C`. Never tried by hand: a drop on the Dock icon, `script/bolt` with the bundle of `main`, Termy with `⇧⌘C`.
- Of git, not tried for real: macOS's question for a password on screen (the answer was tried against a local server), a push on GitHub, a repository in a folder above the project.
- Known limits are in `PROGRESS.md`.

### Key files
- PROGRESS.md: decisions, what is there, measures, limits
- notes/map.md: the folders of `src` and what each file does
- src/app: `app.blood`, `tabs.blood`, `view.blood`, `panels.blood`, `panes.blood`, `main.blood`: state, drawing, loop
- notes/ui.md: measures and colors of Bolt, from its source
- notes/features.md: Bolt's own features, git safety rules, defects marked [CHECK]
- notes/servers.md: every server, [RUN] tried and [READ] only read
- notes/reuse.md: Blood packages to use, terminal, diff, bundle

### Lessons
- **System Events** finds the user's own Bolt under the name `bolt`: always pick the process by its pid.
- **Try it without a window**: `--headless-daemon` as the last argument, with `BOLT_PROBE`, draws the same picture and disturbs nobody. A real window
  only for what macOS does with keys, and only after asking the user.
- **Try it in the window.** Unit tests passed while Enter did not reach the questions and while the wheel scrolled backwards. The probe
  opens a real window, does what `BOLT_PROBE_CLICK` says and takes a picture; its steps are listed at the top of `probe.blood`.
  Use a copy of the files: saving and deleting are real. Without `BOLT_CONFIG` nothing is saved by itself. A click or a key of the user during a run ends up in it, and is lost
  to them: run few, and none while they are typing.
- **Drawing**: in one `v.stack` all text is painted above all boxes. What must cover text needs its own stack, drawn later.
- **Keys under a modal layer** (`blocks_input`) don't reach `on_input` of what is below: bind them inside with `v.key`. A focused field
  keeps its keys: bind ours on it with `v.on_key`.
- **`ui.kit`** takes no colors, only Dark or Light. Its primary button is red. Icon buttons: `ui.kit.icon_button` with a system symbol;
  `button_box` cuts the glyphs of our icon fonts in half.
- **Wheel**: `dy` of `InputKind.Wheel` is how far the view moves down, in points, for a mouse too: add it.
- **Blood**: two closures of one call cannot capture the same mutable local. `for x in xs` borrows, `for x in move xs` takes.
  A closure that captures can't be kept in a variable. A field's default can't be a tuple. `priv` is per file, no modifier is per package.
  A list can't hand out a borrowed element (`-> view T`): write the index out. A channel closes for good when its last sender goes.
  A linear value must be consumed on every path: in tests use `defer`, or collect results, close, then assert.
- **Git**: `pkg/git` gives the same status as `git status --ignored` on three repositories, in 20 ms instead of 750.
- **Servers**: paths must be absolute. Templates complete only if `vue` is installed in the project. After a dot, vtsls's words start with it.
- **Never run the app in `/Applications` without a window**: macOS takes it for the open one, and the user's click on the icon only makes it bounce. Use `dist/bolt`.
- **Symbols in the private areas** come from a Nerd Font of the Mac also when the font of the code has a sign of its own there (`CTLineCreateWithAttributedString` in `native/feel.m`).
- **YAML with `{{ }}`** (Helm): `syntax.unveiled` gives the parser something it can read, and what the YAML server finds wrong in such files is dropped.
- **Icons**: to renew them, `notes/experiments/icons/main.blood.txt` renders the SVGs, `script/icon-font.py` packs them and
  `script/explorer-assets.py` writes names and nesting. Run both on the same pictures: icon numbers come from their order.
  `lucide.ttf` is `lucide-static` 1.96.0 with GitHub's sign added at U+F600: run `script/add-github.py` again after renewing it.
  The script also writes the real left margin of every icon: Lucide's font says 0, and macOS then draws them up to 5 points too far left. With it an icon of size `s` is
  in the middle of a box at `x + (w - s) / 2`: when one looks off, check the font before moving it by eye.
  A command in the menu bar needs a line in `IDS`, which gives its number.
- **User's work repositories** are fine for trying things, read only.
- **This machine's hooks**: every message of the user, also in the middle of a turn, needs the preflight `done` again, and a blocked
  command wrote nothing. `curl` in Bash may be refused: read web sources with context-mode's `ctx_execute`.
- **GitHub**: the active `gh` account is the work one. This repository's own git config uses the personal one; do not switch accounts.

### Instructions
Answer in Italian, concisely, with a short summary first. The user wants whole features finished in one go, without stopping for approval at
each piece: say in a few bullets what you are about to do, then do it all. Work on a branch cut from `main`; when a step is done, with
check, tests and window tries, update `PROGRESS.md` and this file, commit, push and fast-forward `main`: the user agreed.
The user wants work split among agents when it can be: each in a clone of its own under the scratch folder, with `vendor` and `servers/node_modules` copied
(Blood refuses links), one commit per feature, merged here. The next priority is **what the user finds** while using it.
