# What to reuse, and where to leave Zed's path

Checked 2026-12-29 with Blood 0.0.26 (0.0.27 on 2026-12-30 and 0.0.28 on 2026-12-31 asked for no change in our code) on macOS arm64. "Ran" = I compiled and ran it in a scratch package; "read" = from source only.
All of `blood-src` (std, pkg, apps) is MIT, so its code can be copied. Paths without a prefix are inside `blood-src`.
Timings are from one busy machine: use them for the order of magnitude. The scratch sources are in
`experiments/` (`.txt`, so that Blood does not load them); `lab`, `lab2` below are `experiments/threads` and `experiments/icons`.

**Already in the app**, so read the code instead of the snippets here: threads and mail (`mail`, `program`, `scout`), `⌘P`
(`finder`), file watching (`watcher`), icons, long lists (`tree`). Git status is read with `pkg/git`, not with a process.
Terminal (6), diff (7), Markdown (11) and bundle (13) are there too: see the map in `notes/map.md`.

## The one idea that shapes the app

**One pipe, one channel, no timers.** `ui.app.Shell.fd(fd, msg)` wakes the Runner when a descriptor becomes readable. Every
background thread sends its result through one `Channel` and writes one byte to a pipe the Runner watches. Ran with a real
(hidden) window: 5 messages 400 ms apart gave exactly 5 extra turns, each 0.1-0.5 ms after the send, and none while idle.

- How it works (read, `pkg/ui/mac/shell_mac.m:5281`, `pkg/ui/app/runner.blood:1105`): a GCD read source, one-shot, re-armed by the
  Runner after the message was handled. It duplicates the descriptor, so closing yours is safe.
- `Shell.fd` is declared again on every turn inside the `shell` callback. Leaving it out removes the watch.
- The watch hangs on the first live window. With no window open the Runner falls back to a 4 ms poll (`DEGRADED_FD_WAIT_MS`).
- The `update` callback cannot do I/O. Do as `lancet/main.blood` does: empty the mail in the loop body after `r.next(..)`, then
  `r.invalidate(WIN)`. Without `invalidate` the new state is not drawn; `r.wake_now()` draws it at once instead of at the next event.

```blood
/// Worker-to-UI mail: a channel for the values, one pipe byte for the wake.
pub linear struct Mail<T> { ch: std.sync.Channel<T>, rx: std.os.Fd, tx: std.os.Fd }
/// The sending half, one per worker thread.
pub linear struct Post<T> { sink: std.sync.Sink<T>, tx: std.os.Fd }
pub fn pipe_pair() -> (std.os.Fd, std.os.Fd) needs { std.os.Libc, std.sys.ProcSys } fails { std.os.Errno } {
    let p = std.sys.PipePair { read: -1, write: -1 }
    let _ = std.sys.ProcSys.pipe(mut p)?
    for fd in [p.read, p.write] { std.sys.close_on_exec(fd)? }
    (std.os.from_raw(p.read), std.os.from_raw(p.write))
}
pub fn Mail.open<T: std.Portable>() -> Mail<T> needs { std.os.Libc, std.sys.ProcSys } fails { std.os.Errno } {
    let (rx, tx) = pipe_pair()?
    let _ = try { std.os.set_nonblocking(rx)?; std.os.set_nonblocking(tx)? }
    Mail { ch: std.sync.Channel.unbounded<T>(), rx: move rx, tx: move tx }
}
pub fn Mail.fd<T: std.Portable>(m: Mail<T>) -> i32 { m.rx.borrow().raw_fd() }
pub fn Mail.post<T: std.Portable>(m: Mail<T>) -> Post<T> needs { std.os.Libc } fails { std.os.Errno } {
    let raw = std.os.Libc.fcntl(m.tx.borrow().raw_fd(), 67, 3)?
    Post { sink: m.ch.sink(), tx: std.os.from_raw(raw) }
}
/// Empties the pipe first, then the channel: a value sent in between leaves a byte behind.
pub fn Mail.take<T: std.Portable>(m: Mail<T>, mut out: Vec<T>) needs { std.os.Libc } {
    let junk: [u8; 256] = [0; 256]
    loop {
        let n = m.rx.read(mut junk) catch { std.os.Errno { .. } => 0 }
        if n < 256 { break }
    }
    let _ = m.ch.drain(mut out)
}
pub fn Post.send<T: std.Portable>(p: Post<T>, move item: T) -> bool needs { std.os.Libc } {
    if p.sink.send(move item) is .Err(_) { return false }
    let _ = try std.os.Libc.write(p.tx.borrow().raw_fd(), [1u8])
    true
}
// `Post.close` and `Mail.close` release the channel half and close the descriptors.
```

```blood
while r.next(mut a, { s, mut sh => { sh.window(WIN, "Bolt", 1200.0, 800.0); sh.fd(mail_fd, .Mail) } }, draw, update) {
    m.take(mut news)
    for n in news { a.hear(n) }
    if !news.is_empty() { news.clear(); r.invalidate(WIN); r.wake_now() }
}
```

Rules the compiler taught me:
- `std.sys.Threads.Live`, `std.os.Libc`, `std.sys.ProcSys` and `std.tasks.PoolTasks` can only be provided in `main` or a `test`; other
  functions declare `needs`. `Threads` is not part of `std.sys.Host`.
- `std.sys.Thread.spawn(move arg, { move a => .. })` gives a `Result`; the error holds the linear `arg` back, so each job type needs a function that closes it.
- Shareable services reach a thread as they are (`Fs`, `Clock`, `Process`, `Libc`, `ProcSys`). For the pool, write `provide { std.tasks.PoolTasks } { .. }` inside the entry closure in `main`.
- Values in a `Channel` must be `std.Portable`: owned data, no views.

## 1. Language server pipes

**Choice:** own `posix_spawnp` over `std.sys.ProcSys` (35 lines, no C) and two blocking threads per server. The reader frames and
parses, then posts finished values; the writer takes `Vec<u8>` from a channel. Ran with `/bin/cat`.
- `std.sys.spawn_io` / `IoChild` cannot do it: its descriptors are private, there is no accessor, and one `mut` handle serves both reading and writing.
- `PipeChild` is the same. `pty.Pty.wait_handle().as_raw_fd()` does give a descriptor, but only for terminals.
- Call `std.sys.Process.ignore_sigpipe()` in `main`, or a server that dies kills the editor on the next write.
- `0x4000` is `POSIX_SPAWN_CLOEXEC_DEFAULT` (macOS only): the child gets no other descriptor of ours, whatever other threads open.
- An app started from Finder has a bare `PATH`. Copy `search_path` from `lancet/serve.blood` and pass the full `env`.
- To stop: send `shutdown` + `exit`, then `ProcSys.kill(0 - pid, SIGKILL)` for the whole group, close the channel, join, `ProcSys.wait`.
  Join from a worker, not from the UI thread, if the server gets time to finish.
- **Rejected:** lancet's `sh.every("poll", 16 ms or 250 ms)` with `read_stdout_within(.., 0)`: wakes the CPU for ever and adds up to 250 ms to an answer.

```blood
/// `posix_spawnp` with both pipes in our hands: `std.sys.IoChild` hides its descriptors.
pub fn spawn(program: str, args: Vec<str>, env: Vec<str>, cwd: str) -> Child needs { std.os.Libc, std.sys.ProcSys } fails { std.os.Errno } {
    let (in_read, in_write) = pipe_pair()?
    let (out_read, out_write) = pipe_pair()?   // in the lab version: close the first pair when this fails
    let pid = std.sys.SpawnPid { value: 0 }
    let code: i32 = {
        let acts = std.sys.SpawnActions { words: [0; 12] }
        let _ = std.sys.ProcSys.actions_init(mut acts)
        let _ = std.sys.ProcSys.actions_dup(mut acts, in_read.borrow().raw_fd(), 0)
        let _ = std.sys.ProcSys.actions_dup(mut acts, out_write.borrow().raw_fd(), 1)
        let _ = std.sys.ProcSys.actions_open(mut acts, 2, "/dev/null", std.os.O_WRONLY, 0)
        let _ = try std.sys.ProcSys.actions_dir(mut acts, cwd)
        let attrs = std.sys.SpawnAttrs { words: [0; 48] }
        let _ = std.sys.ProcSys.attrs_init(mut attrs)
        let sigs = std.sys.SigSet { words: [0; 16] }
        sigs.words[0] = 1 << 12
        let _ = std.sys.ProcSys.attrs_sigdefault(mut attrs, mut sigs)
        let _ = std.sys.ProcSys.attrs_pgroup(mut attrs, 0)
        let cloexec_default: i16 = 0x4000
        let _ = std.sys.ProcSys.attrs_flags(mut attrs, std.sys.SPAWN_SETPGROUP | std.sys.SPAWN_SETSIGDEF | cloexec_default)
        let argv: Vec<str> = [program.clone()]
        for a in args { argv.push(a.clone()) }
        let rc: i32 = std.sys.ProcSys.spawn_attrs(mut pid, program, .Some(acts), .Some(attrs), argv, env) catch { std.os.Errno { code } => code }
        let _ = std.sys.ProcSys.actions_destroy(mut acts)
        let _ = std.sys.ProcSys.attrs_destroy(mut attrs)
        rc
    }
    let _ = try std.os.close(move in_read)
    let _ = try std.os.close(move out_write)
    if code != 0 { fail std.os.Errno { code } }   // close in_write and out_read first
    Child { pid: pid.value, input: move in_write, output: move out_read }
}

/// Blocks in `read`. Frame and parse JSON-RPC here, so the UI thread gets finished values.
fn read_loop(move j: ReadJob) needs { std.os.Libc } {
    let ReadJob { id, fd, post } = move j
    let open = true
    while open {
        let buf: Vec<u8> = []
        let n = buf.read_from_fd_upto(fd, 65536) catch { std.os.Errno { .. } => 0 }
        open = n > 0 && post.send(.Chunk { from: id, bytes: move buf })
    }
    let _ = post.send(.Gone { from: id })
    let _ = try std.os.close(move fd)
    Post.close(move post)
}
// write_loop: `queue.recv()`, then `Libc.write` until the message is out; a slow server never stops the UI.
```

## 2. Background work, cancellable

**Choice:** a few long-lived threads (git, search, files), each with a request channel, all posting to the same mail. Cancel by number: the UI
stores the newest job id in a `Shared<Atomic<u64>>`; the worker compares between files and the UI drops answers with an old id. Ran.
- For git, use `spawn` from point 1 and `kill(-pid)` to cancel. `std.sys.Process.run_status(cmd)` with `cmd.timeout_ns` is enough for short commands,
  but it cannot be cancelled from another thread.
- CPU work inside a worker: `std.tasks.par_map_dynamic(items, chunk, f)`. It steals work and keeps order.
- Git's own rule from lancet (`repo.blood`): run write commands one at a time, and refresh status 400 ms after the last change, not on each event.
- **Rejected:** `scope`/`fork` around the UI loop (as `apps/bterm/main.blood` does): every task has to end before the scope does, and the state needs mutexes.

```blood
/// One long-lived worker: takes requests, drops the ones that are no longer the latest,
/// and spreads each over the pool.
fn ask_loop(move a: Asks) needs { std.sys.Fs, std.os.Libc, std.tasks.Tasks } {
    let Asks { queue, latest, post } = move a
    loop {
        let (job, word) = queue.recv() catch { std.sync.ChannelClosed { .. } => break }
        let files: Vec<str> = ["$word.a", "$word.b"]
        let old = latest.with { l => l.load(.Relaxed) != job }
        if old { continue }
        let names = std.tasks.par_map_dynamic(files, 16) { f =>
            if latest.with({ l => l.load(.Relaxed) != job }) { "" } else { std.text.ascii_lower_str(f) }
        }
        let _ = post.send(.Files { job, names: move names })
    }
    // release queue and latest, close post
}
```

## 3. Search in the project

**Choice:** `pkg/walk` once to build the file list, then our own loop over that list on the pool with `regex.Matcher`. About 150 lines.
- `walk.Walk.new(walk.Options { sorted: false, ..walk.Options.from_strs([root]) })`, `w.next()`; honours nested `.gitignore`. Ran: 4,957 files in 23-39 ms.
- `regex.Matcher.compile(pat, regex.CompileOptions {})`, `regex.find_all_bytes(m, bytes)`; literals already take the SIMD path. Reuse a
  `Scratch` with `find_all_bytes_into_scratch`. Ran: `fn \w+_window` in 78 MB / 4,957 files, files already in the system cache, read and search: **41 ms on 8 threads**, 106 ms on one (472 ms cold).
- Lookaround and backreferences need `regex.compile_pcre` (a slower engine with a work limit); use it only when `Matcher.compile` answers `Refused`.
- From `apps/bgrep` take ideas, not files: skip a file with a NUL in the first 64 KiB, read in 256 KiB steps, send results in batches.
  Its search is tied to its command-line options across about 50,000 lines (tests included).
- Search open, unsaved tabs from memory first, as `lancet/io.blood` `hunt` does.
- **Rejected:** starting `bgrep --json` or `rg`: another binary to sign and ship, JSON to parse back, and unsaved text is not seen.

## 4. Cmd+P

**Choice:** `pkg/fuzzy`: `Matcher.new(.Smart)`, `rank_lines(query, paths, 100, .Fuzzy) -> Vec<Ranked { index, score }>`, then
`match_indices` only for the visible rows to highlight letters. Ran on 50,000 paths: 0.3 ms ("e"), 1.6 ms ("edsrc"), 3.7 ms (three words).
That is fast enough for the UI thread; no worker needed. Add the open-recently bonus ourselves, on the 100 results.
- It scores the whole path. Rank the file name first (score the name, add the path score) to match what Zed shows; Zed's order is not reproduced for free.
- **Rejected:** bfff (MIT, 6,700 lines): faster on huge trees and forgives typos, but it is published for Linux x86-64, not measured on ARM, and has no watcher or recent-file ranking.

## 5. File watching

**Choice:** `pkg/watch` on its own thread, posting to the mail. On macOS it is FSEvents with one stream per root, so a big tree costs one subscription. Ran:
a change arrives after 51-55 ms (50 ms of that is `coalesce_ms`), `.git/HEAD` is reported, `node_modules` is not.
- The internal pipe is private, so it cannot go straight into `Shell.fd`. `next_batch(out, 500)` sleeps in `poll`; the limit only bounds quitting time.
- `Config.opencode()` ignores `.git`: do not use it, the git panel needs `HEAD`, `index` and `refs`.
- `gitignore: true` reads only the root's `.gitignore`. Check paths against our own file list too.
- `take_overflow` means "events were lost": read the whole root again. A branch switch in a big repository can cause it.
- Blood's own atomic writes show up as `.NAME.blood-tmp-*`: filter them. Pass a resolved path (`/private/var`, not `/var`).
- Needs `caps: [.Clock, .Env, .Fs], allow_ffi: true` in `package.blood`.
- **Rejected:** `stat` of open files when the window gets focus (lancet): new files and outside git commands stay unseen until a click.

```blood
/// Owns the watcher. `next_batch` sleeps on the FSEvents pipe, so an idle folder costs nothing.
pub fn watch_loop(move e: Eye) needs { std.sys.Fs, std.sys.Clock, std.os.Libc } {
    let Eye { root, stop, post } = move e
    let cfg = watch.Config { ignore: [".git/objects/**", "node_modules/**"], coalesce_ms: 50, gitignore: true }
    let opened: Option<watch.Watch> = try { .Some(watch.Watch.open(move cfg)?) } catch { std.sys.IoError { .. } => .None }
    if move opened is .Some(w) {
        let _ = w.attach(root)
        let batch: Vec<watch.Event> = []
        let over: Vec<watch.Overflow> = []
        while !stop.is_set() {
            let _ = w.next_batch(mut batch, 500) catch { std.sys.IoError { .. } => break }
            let paths: Vec<str> = [e.path.clone() for e in batch]
            if w.take_overflow(mut over) > 0 { paths = [root.clone()] }
            batch.clear()
            over.clear()
            if !paths.is_empty() { let _ = post.send(.Changed { paths: move paths }) }
        }
        watch.Watch.close(move w)
    }
    Stop.close(move stop)
    Post.close(move post)
}
```

## 6. Terminal

**Choice:** `pkg/ui/terminal`, the library under the official `apps/bterm`. State `PaneState` (`feed`, `handle_input`, `tick`, `set_metrics`,
`set_custom_theme`), drawing `ui.terminal.view_pane(state, mut v)`, process `LocalSession` (`spawn_with_env`, `poll_read`, `send`, `resize`, `wait_handle`). Read only.
- Wake: `if session.wait_handle().as_raw_fd() is .Some(n) { sh.fd(n, .Term) }`. No thread needed. lancet's `Shell.fd` proves the pattern.
- We get selection, find, links, IME, Kitty keyboard and images, shell marks (OSC 133/7) and compressed scrollback.
- Its colours are 16 ANSI plus background, cursor, selection (`ui.terminal.Theme`), and its faces are fields of `PaneState`: map the Bolt theme and font there.
- Cost: it brings `pkg/http`, so more capabilities to approve and a bigger binary (not measured). Limit reads per turn as lancet does (64) so `cat big.log` does not freeze the UI.
- **Rejected:** lancet's way (`pkg/vt` + `pkg/pty` + 220 lines of its own): smaller, but one terminal, no find, no IME preview. It is the fallback if the binary grows too much: `shell.blood`, `term.blood`, MIT.

## 7. Diff and git marks

**Choice:** `pkg/diff`: `Differ.new(base)` once per file with the `HEAD` bytes, `d.update(current, .Standard)` after edits, `d.edits()`. Ran: 50,000 lines
with 100 changes in **0.24 ms**, 0.18 ms for an update. So diff on every key press, on the UI thread.
- Copy `compare` from `lancet/git.blood` (25 lines, MIT): it turns edits into added / changed / removed marks. A deletion is a mark with `from == to`.
- `diff.compare(a, b, opts, context)` and `Section` give folded context for the diff view; `group_hunks` gives hunks for staging single hunks.
- Get base text with one `git cat-file --batch` process kept open, instead of one `git show` per file. The long `allow_callbacks` list for the manifest is in `lancet/package.blood`.
- **Rejected:** parsing `git diff` for the gutter: it needs a saved file and a process per change. hemodiff has good ideas (moved lines, meaning-aware
folding) but is GPL-3: do not copy code.

## 8. Material icons in colour

**Choice: turn the 1,252 SVGs into one colour font and draw icons with `paint_text`.** Ran, and looked at the screenshot: same look as the bitmaps.
An icon becomes a character: placed by hand like the file name next to it, in the same draw pass, cached in the glyph atlas by the framework, no upload code, no
image ids, and `color.a` dims ignored files. File: 2.5 MB with 32 px and 64 px strikes.

```blood
r.font(FACE_ICONS, "$resources/icons.ttf")     // FACE_ICONS = 20, any slot from ui.FACE_USER (16) up
let _ = v.paint_text(icon, ui.PaintText { at: ui.Rect { x, y, w: 24.0, h: ROW }, color: fg, font: ui.Font { face: FACE_ICONS, size_pt: 16.0, explicit_face: true } })
```

How to build it, once, at packaging time (the working script is `sbix.py` in the scratch folder `lab2`; 70 lines of plain Python, no packages):
1. `svg.render(doc, 32, 32)` and `64, 64`, then `image.png_encode`: all 1,252 render without error in 60 ms and 143 ms. `pkg/svg` has no `<clipPath>`
   (4 files) and no `<radialGradient>` (1 file): look at those five by eye.
2. A TrueType file with an `sbix` table (Apple's bitmap glyphs): glyph N = character `0xF0000 + N`, advance = 1 em, one dummy outline per glyph.
3. Also write the name -> character table; file name and extension rules come from `material-icon-theme.json`, already in Bolt.

- The colour atlas is 1024 x 1024 at most: several hundred 32 px icons on screen at once, far more than a window shows.
- The font must be a file on disk (`Contents/Resources`); `Runner.font` takes a path, not bytes. The icons' own licence (MIT) goes in the bundle.
- One-colour interface icons: `v.icon` with SF Symbols, or put Bolt's 292 SVGs in a second font. sbix ignores the text colour, so for tinted icons use an outline font.
- **Rejected:** `Window.upload_image` + `View.image` (also ran). It works at 48 µs per icon and needs no font, but there are only 256 image slots per window, one texture
and one draw call per icon, and each icon must be a layout node. Good for image previews. `v.icon` with `IconKind.File` shows Finder's icon for the file, not ours.
No public call draws a part of a texture, so a hand-made atlas is not possible.

## 9. Long lists

**Choice:** no list widget. Keep a flat `Vec` of the *visible* nodes (closed folders contribute one row), fixed row height, and paint
`first = scroll / ROW_H` up to `first + rows + 1`. Cost depends on the window, not on 50,000 rows. Pattern: `lancet/view.blood:428`.
- Hit test is the same division; painted rows need a `View.describe` for VoiceOver. Expanding a folder inserts a slice into the `Vec`, one `memmove`.
- For rows of different heights (diff with folds, markdown, commit list): `ui.VList` (`from`, `shown`, `scroll_by`, `resize`), a Fenwick tree with
  sticky headers. `VList.from` and `scroll_to` take 1/64 point units; `push` and `resize` take points.
- **Rejected:** `v.list` for the tree: it lays out nodes per row and rebuilds the frame on every resize (`pkg/ui/README.md`, Limits).

## 10. Fonts

Ran with screenshot: regular, italic and ligatures all work.
- `Runner.font(face, spec, weight)`: a spec with `/` is a file (`.ttf`, `.otf`, `.ttc`: first face only, `weight` ignored); without `/` it is a family name
  plus `weight` 0-3, or a PostScript name. Slots 16-255 are ours. A wrong name silently shows the system font: use `Window.font`, which answers `bool`.
- One slot per style: there is no italic flag. Ligatures are on by default for our slots. Turn them off with `Window.font_features(face, "-calt,-liga")` through `r.with_window`, once per window.
- A ligature forms only inside one `paint_text` call. Token colours split runs, so keep an operator such as `=>` in one run. The caret can stay on the cell grid.
- Cell width: `Window.measure_text("MMMMMMMMMM", pt, FACE, "") / 10`, for an own slot use `v.measure_text(text, font)`. Changes with size: measure again.
- Ship Lilex (OFL, already in `bolt/assets/fonts/lilex`, 4 files). Variable fonts load only their default style (read, not tried).
- **Rejected:** `ui.FACE_MONO` (SF Mono) alone: no ligatures, no italic slot.

## 11. Markdown

**Choice:** `pkg/md`: `md.parse_events(src, .Gfm, { batch, mut inl => .. })` gives blocks (`Heading`, `Para`, `Code`, `Item`, `Table`) with byte spans, and `Inlines.parse(text, emit)`
gives text, code, links, emphasis. Draw with our own 200-line painter: hover boxes and the preview share it. Colour fenced code with our tree-sitter. Read only.
  Cache wrapped lines by (revision, width); `batch` views die with the call.
- **Rejected:** `md.to_html` with a web view: a second engine for a hover box. lancet strips markdown to plain text, which loses code blocks in hovers.

## 12. JSON for language servers

**Choice:** `std.json.Value.parse_bytes(body)` on the reader thread, with `get_view` / `at_view` / `as_str_view` (no copies), and turn it into our own structs there.
Ran on a 5 MB completion list (20,000 items): `Value` 6.3 ms, `@derive(std.Json)` 8.5 ms, `Cursor` reading one field 4.9 ms.
- All three are quick, so pick the one with the least code. `Cursor` scans again for each field, so it wins only when one or two fields are needed.
- `@derive(std.Json)` fits what we send. LSP answers are full of "this or that" types, which fits `Value` better.
- Use `Cursor` first to read `id`/`method`, and drop the body of an answer to a cancelled request without parsing it.
- Send incremental `didChange` (ranges in UTF-16; `Text.col16` exists). Whole-file sync costs O(file) per key.
- **Rejected:** `pkg/jsonrpc`: strict JSON-RPC with typed params, no `Content-Length` framing, and it would not remove our own LSP types.

## 13. The .app bundle

No built-in tool: `blood build` makes only the executable. Write `script/bundle` (~60 lines of shell) from two MIT examples:
- `apps/bterm/scripts/package-mac.sh`: Info.plist, icon through `actool` or `iconutil`, picks a Developer ID / Apple Development / ad-hoc signature by itself.
- `c2/goamaan_Vein/scripts/release.sh` (github.com/goamaan/Vein, MIT): `codesign --options runtime --timestamp`, `notarytool submit --wait`, `stapler staple`, `ditto` zip.
- Set `LSMinimumSystemVersion` 15.0 and `CFBundleDocumentTypes` with `public.folder` and `public.text` for "Open With".
- Ad-hoc signing (`codesign --force --sign -`) is enough on this Mac. macOS asks for folder permissions again when the signature changes, so use a fixed identity soon.
- **Rejected:** a packager in Blood: neither the toolchain nor the listed projects have one, and `codesign` and `actool` are commands anyway.

## 14. lancet compared with Zed

Better than Zed, take it:
- One state, one `draw`, one `update`, and a list of `effects` run by `main`: easy to test, and there are no entity handles or async contexts.
- `mmap` for files over 32 MB and nothing held twice. Our contiguous buffer can do it too: map read-only and copy at the first edit.
- Highlight only what is visible, with a time budget per turn (`hl.pending`), and draw first.
- Many carets as one edit plan, and undo that restores them (`doc.blood`, 796 lines): port it to our contiguous buffer. Save writes a temp file, keeps the mode, then renames (`io.blood` `write`).
- Reads VS Code themes and `keybindings.json`; shortcuts work on non-Latin layouts (`keys.blood`).
- `--shot` mode measures key-to-frame p50/p99 and saves a PNG (`shot.blood`): copy it as our speed test from day one.

Weak points, avoid:
- Polls servers (16/250 ms) and git (40 ms) with timers instead of a descriptor.
- `git show` and the project walk run on the UI thread; search runs there in 8 ms slices on one core (point 3: 41 ms in all on the pool).
- Sends the whole file to the server on each change and stops at 4 MB; git marks stop at 1 MB.
- Line lexer (`pkg/syntax`), not a parser: Vue, PHP, CSS, SCSS and Go share one "generic" lexer. No watcher, one terminal, one window.

Other projects (MIT unless noted; README and file layout only, except where a file is named):
- Muoi also wakes its Runner through `sh.fd` (on a signal descriptor). `bench/file-search/src/watch.blood`: an index thread kept fresh by a watcher thread.
- msalexms/blood-editor: bracket matching, comment toggle, move/duplicate lines, auto-indent in ~1,000 lines without UI. Good source for those commands.
- vein-code freezes the UI while a command runs, by its own STATUS.md. blood-runes serves Svelte only. bigjson is a terminal JSON viewer. cicatrix is a query
  cache for compilers: more than we need.

## Not checked

- Behaviour of the wake pipe after closing the only window and opening another one: the source says the watch is attached again; not run.
