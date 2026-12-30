# Rules for agents that work in parallel

Bolt is an editor written in Blood for a Vue/Nuxt/TypeScript developer on macOS, a rewrite of the first Bolt (a GPL-3 Zed fork, on the branch `bolt-rust`).
Each owns one group of `notes/coverage.md`, in a clone of its own (path and branch in its prompt).

- Work ONLY in your clone. Never touch ~/Projects/bolt or the running app. No push, no branch switch.
- First load the `blood` and `keep-it-simple` skills, read AGENTS.md, HANDOVER.md ("How it works", "Lessons"), notes/coverage.md, notes/ui.md for measures.
- Behaviour: read the real source (Bolt; VS Code when AGENTS.md says so) for each item before writing it, never guess. Read for behaviour and measures only: never copy or
  translate GPL code. Where Bolt and VS Code differ, Bolt wins for looks and defaults.
- Everything clickable you add or meet in your area: hand pointer (`App.clickable`), hover state, tooltip with keys for icons, selected/pressed state where Bolt has one. The
  user has complained about exactly this. Buttons around the text go in `App.knobs`.
- Look like Bolt: sizes and colours from notes/ui.md, icons from assets/icons/lucide.ttf.
- Real keys: the space bar arrives as `Key { Space }`, keys with Option as characters; `post_event` in the probe can send keys by code. Test the way macOS sends it.
- The window thread never waits. Cost per key matters: after touching text, doc, edit, syntax or what runs per key, run `dist/bench FILE` before and after.
- Others work in parallel on the other groups and I merge everything: keep changes local, prefer new files for new things, append to enums and tables instead of
  reordering them, no reformatting or renaming of what is not yours. Array sizes (`LISTED`, `IDS`) will conflict: fine.
- Smallest change that fully does the item. No new dependency or setting without need; new settings use VS Code's or Zed's name. Comments only for what the code can't show.
- One commit per item or small family, messages in the style of `git log`, no attribution lines. Do not edit PROGRESS.md, HANDOVER.md, README.md or notes/.
- Tests: focused ones beside the existing ones, driven through real events where possible. Five agents share an 8-core Mac: run only the tests you touch or reach
  (`blood test -k NAME`), then `blood check` and `blood lint` at the end; not the full suite. A server test that fails under load: run it again alone.
- See it: `blood build bolt.main -o dist/bolt`, then the probe with `--headless-daemon` as the last argument (header of probe.blood), on copies under your clone's parent folder,
  with BOLT_STATE and BOLT_CONFIG in temporary folders when sessions or settings matter. Look at the pictures with Read. Never open a real window.
- Stop only processes you started. If an item is disproportionate or impossible, leave it and say exactly why.

Report, at most 35 lines: each item done or not and how it was checked; what could not be tried without a real window; new commands, keys, settings; limits that stay;
lines for HANDOVER; existing bugs you noticed.
