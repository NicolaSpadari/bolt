# Bolt: rules for agents

- Read `HANDOVER.md`, then `PROGRESS.md`. Load the `blood` skill before touching `.blood` files.
- Answer the user in Italian, concisely.
- Own code, MIT. Zed and Bolt are GPL-3: read them for behavior and measures, never copy or translate their source.
  Lancet and everything in the Blood repository are MIT.
- VS Code-like behavior: read the VS Code source and replicate the exact rule, never guess.
- The interface follows `notes/ui.md`, features follow `notes/features.md` (points marked [CHECK] are Bolt's defects:
  decide, don't copy), servers follow `notes/servers.md`, reuse and threads follow `notes/reuse.md`.
- Before writing anything, check what Blood already offers (`std`, `pkg/ui`, `ui.kit`, the other packages). If it does the job, use it;
  write our own only when it is missing or falls short, and say why. Then take the behavior from Zed or VS Code, the look from Bolt.
- No AI features of any kind.
- Minimal by default: at the start show only what Bolt shows (explorer, search, git panel, a footer with few things). Anything else is off,
  reached by key, command or setting.
- One panel per job: Source Control is Bolt's, Zed's git panel is not ported.
- The window thread only handles input and draws: no waiting, no timers that poll.
- Before finishing: `blood check`, `blood test`, a try with the probe (`--headless-daemon`: a real window only after asking the user), and `dist/bench` when `text`, `doc`, `edit` or
  `syntax` change.
- The Blood version is pinned. Move it only by itself, not in the middle of a feature, together with the `blood` skill and `BLOOD` in `main.blood`.
- A new file goes in the folder of `src` of its area, with its tests beside it, and in `notes/map.md`.
- A finished step is committed, pushed and fast-forwarded into `main`: the user agreed. Anything else only when asked. Never force-push.
