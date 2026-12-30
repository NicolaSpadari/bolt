<div align="center">

<img src="docs/icon.png" width="112" alt="Bolt icon">

# Bolt

**A lightweight, native IDE for the web, made for Vue and the frontend.**<br>
The editor, the git panel and the search you use every day, and nothing you don't.

![macOS 15+](https://img.shields.io/badge/macOS-15%2B%20Apple%20Silicon-22262d?style=flat-square&logo=apple&logoColor=white)
[![Blood](https://img.shields.io/badge/written%20in-Blood-b3202c?style=flat-square)](https://blood-lang.org)
[![License: MIT](https://img.shields.io/badge/license-MIT-22262d?style=flat-square)](LICENSE)

[Features](#features) · [Speed](#speed) · [Install](#install) · [Settings](#settings) · [Limits](#limits) · [Development](#development)

<br>

<img src="docs/screenshots/editor.png" width="820" alt="A Vue component with completions and their documentation">

</div>

## Why

VS Code's workflow is comfortable, but it runs on Electron. Bolt keeps the parts that matter for frontend work in
a native app drawn on the GPU: no Electron, no AI, no telemetry, no account.

It is written from scratch in [Blood](https://blood-lang.org). The first Bolt, a fork of Zed in Rust, is on the
[`bolt-rust`](https://github.com/NicolaSpadari/bolt/tree/bolt-rust) branch: this one looks and works like it, but shares no
code with it.

## Features

- **Vue first**: completions, types, rename and automatic imports in script and template, from the standard language
  servers. TypeScript, CSS, SCSS, Tailwind, HTML, JSON and YAML too.
- **Source Control** as in VS Code: stage, commit, amend, sync, stashes, branches, conflicts, and each change staged or
  taken back by itself.
- **Search and replace** in the whole project, with live results.
- **Linting and formatting**: ESLint, Stylelint and the project's own Prettier, by hand or on saving.
- **Terminal** with tabs, splits and links, and **tasks** from `package.json`, `.vscode` or `.zed`.
- **Translations in place**: `t('cart.title')` shows its text, and Iconify names show their icon.
- **Explorer** with file nesting, drag and drop, and undo.
- **Several carets, splits, folding**, a command palette, and sessions that come back as you left them.

<div align="center">
<img src="docs/screenshots/git.png" width="405" alt="The Source Control panel with the changes of a file">
<img src="docs/screenshots/search.png" width="405" alt="Search in the project with live results">
<br><sub>A made-up project.</sub>
</div>

## Speed

| | |
| --- | --- |
| CPU for a key press | 0.8 ms |
| From key to frame, at 120 Hz | 10 ms median, 10.7 ms p99 |
| Searching 1,979 files | 37 ms, first result after 17 ms |
| Memory, without language servers | about 100 MB |

Measured on one Apple Silicon Mac, one run each. How to repeat them: [notes/measure.md](notes/measure.md).

## Install

There is no download of this version yet, and the [releases](https://github.com/NicolaSpadari/bolt/releases) are those of
the Rust one: build it from source. It needs an Apple silicon Mac with macOS 15, Blood 0.0.26, the Xcode
Command Line Tools and Node, which the language servers use.

```sh
./script/vendor             # tree-sitter and the grammars, at fixed commits
(cd servers && npm ci)      # the language servers
./script/bundle             # dist/Bolt.app
```

Then drag `dist/Bolt.app` to Applications. It is signed for the Mac that builds it, or with the identity in
`BOLT_SIGN`.

To open files from a terminal, `./script/bolt PATH[:LINE[:COL]]`. Links like `bolt://file/PATH:LINE:COL` work too.

## Settings

`⌘,` opens the page of the settings, `⌥⌘,` the file: `~/.config/bolt-blood/settings.json`, with `keybindings.json`
beside it. Both use VS Code's names and allow comments:

```json
{
  "editor.formatOnSave": true,
  "editor.wordWrap": "on",
  "git.blame.editorDecoration.enabled": false
}
```

The project's `.zed/settings.json` comes over them for indentation, saving, formatting and language servers.

## Limits

macOS on Apple Silicon only, and still young. There are no extensions, no debugger and no side by side view of the
changes. The whole list is in [PROGRESS.md](PROGRESS.md#known-limits).

## Development

```sh
blood test
blood build bolt.main -o dist/bolt
./dist/bolt PROJECT_FOLDER FILE...    # from this folder, or with BOLT_HOME set to it
```

`BOLT_CONFIG` and `BOLT_STATE` choose other folders for settings and sessions. What each source file does is in
[notes/map.md](notes/map.md), decisions and progress in [PROGRESS.md](PROGRESS.md).

## License

[MIT](LICENSE). The grammars and tree-sitter are MIT too. File icons: Material Icon Theme, Apache-2.0; interface icons:
Lucide, ISC; code font: Lilex, OFL; nesting rules: antfu, MIT. Their licenses are next to them in `assets/`.
