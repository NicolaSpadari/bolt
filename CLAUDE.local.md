# Bolt (local agent rules — this file does not exist upstream, keep Bolt rules here, never in Zed's CLAUDE.md)

- Read `HANDOVER.md` and `PROGRESS.md` first; they hold plan, decisions and state.
- Before touching any upstream (non-`crates/bolt_*`) file, follow the rules in `notes/upstream-sync.md` and
  `notes/minimal-strip.md`, mark the edit with `// BOLT:` and list it in PROGRESS "Upstream touch points".
- Answer the user in Italian, concisely.
- The `.rules` HARD RULE that prepends the `> [!IMPORTANT]` / `> Remove this line…` review marker to `README.md` is
  for upstream Zed PRs and does not apply to Bolt: never add those lines (the user reviews by asking for a debug run).

## Disk hygiene (`target/`)
Cargo never deletes stale artifacts: every hash change (Cargo.lock, features, `-p` vs workspace, RUSTFLAGS, toolchain)
adds a new copy under `target/<profile>/build/<crate>/<hash>/`. Use `script/bolt-sweep` instead of `cargo clean`:
- `script/bolt-sweep` (`--dry-run` to only measure) after each sync and each release build: removes the units Cargo no
  longer uses and the incremental caches untouched for 2 days. `script/bolt-sync --continue` already runs it.
- Do not use `cargo-sweep`: unmaintained, it does not see Cargo's current layout and cleans nothing.
- Never remove `target/debug` wholesale unless asked: incremental builds are wanted.
