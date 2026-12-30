# What Bolt does and we don't yet

From a census of Bolt's source on 2026-12-29 (settings, keymap, menus, crate by crate) and from what the user met using the app.
Bolt paths are under `crates` on the branch `bolt-rust`; `D` is `assets/settings/default.json`, `K` is `assets/keymaps/default-macos.json`.
Bolt is GPL-3: read it for behavior and measures, never copy. A line leaves this file when it is done; a limit that stays goes to `PROGRESS.md`.

**For everything that can be clicked (user):** the hand as pointer (`App.clickable`), a hover state, a tooltip with its keys when it is an icon, and a
pressed or selected state where Bolt has one. A thing without them is not finished.

## Left
- Go to Declaration: no server tried has it
- Discard for good (`⌥⌘⌫`) in the explorer; blame column: menu of its lines, kept in the session
- `⌥⌘G B` for the blame column: our own keys have no chords, `App.stroke` knows only the user's

## Decided by the user: leave as they are
- Our keys where Bolt's do something else: `⌃⌘←→`, `⇧F12`, `⌘F12`. Signature help shows by itself.
- No search of the project in a popup: `notes/experiments/quick-search.patch` has it, written and tested.
- TypeScript stays as it is until Vue's content mapper is out of alpha: `notes/servers.md` has the measures. Then TypeScript 7 inside the editor only, never in the projects.

## Not asked for: propose before building
Several folders in a window, minimap, call hierarchy, outline panel, worktrees, encodings, CSV preview, sort lines, change case, fold by level, bookmarks.

## Same as Bolt: don't build
Off there by default: icons, git colors and marks of errors on tabs, sticky scroll, rainbow brackets, minimap, code lens, counts and git letters in the explorer.
