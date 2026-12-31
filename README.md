<div align="center">

<img src="docs/icon.png" width="112" alt="Bolt icon">

# Bolt

**A lightweight, native IDE for the web, made for Vue and the frontend.**<br>
The editor, the git panel and the search you use every day, and nothing you don't.

[![Latest release](https://img.shields.io/github/v/release/NicolaSpadari/bolt?style=flat-square&color=22262d)](https://github.com/NicolaSpadari/bolt/releases/latest)
![macOS 15+](https://img.shields.io/badge/macOS-15%2B%20Apple%20Silicon-22262d?style=flat-square&logo=apple&logoColor=white)
[![Blood](https://img.shields.io/badge/written%20in-Blood-b3202c?style=flat-square)](https://blood-lang.org)
[![License: MIT](https://img.shields.io/badge/license-MIT-22262d?style=flat-square)](LICENSE)

[Install](#install) · [Features](#features) · [Speed](#speed) · [Shortcuts](#shortcuts) · [Settings](#settings) · [Limits](#limits) · [Development](#development)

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

### Vue and the frontend

- **Completions, types and rename** in script and template, with automatic imports of components, from the standard
  language servers. Vue 3 and 2.7, TypeScript, CSS, SCSS, Tailwind, HTML, JSON and YAML.
- **Linting and formatting**: ESLint, Stylelint and the project's own Prettier, by hand or on saving, with quick fixes.
- **Translations in place**: `t('cart.title')` shows its text, placeholders included; the key is back on the line of the
  caret and on hover.
- **Iconify icons in place**: `i-lucide-check` shows the icon, read from the project's own packages.
- **Tailwind colors** beside their classes and in the completions.

### Git

- **Source Control as in VS Code**: stage, commit, amend, sync, publish, stashes, branches and merges.
- **Each change by itself**: stage it, or take it back, from the changes of a file or from its mark in the margin.
- **Conflicts** in the text, with Accept Current, Incoming or Both; who wrote each line, and the history of a file.

### Everything else

- **Search and replace** in the whole project, with live results, and undo.
- **Terminal** with tabs, splits and links. **Tasks** from `package.json`, `.vscode` and `.zed`, with a button beside each script
  and test.
- **Explorer** with file nesting, drag and drop, git colors, and undo.
- **Editing**: several carets, splits, folding, a selection that grows with the syntax, tag pairs, `.editorconfig`.
- **Previews** of Markdown, scrolling with the text, SVGs and images.
- **Nothing is lost**: tabs, carets and unsaved text come back as you left them.
- **Minimal by default**: explorer, search, git and a small footer. The rest is a shortcut or a setting away.

<div align="center">
<img src="docs/screenshots/git.png" width="405" alt="The Source Control panel with the changes of a file">
<img src="docs/screenshots/search.png" width="405" alt="Search in the project with live results">
<img src="docs/screenshots/translations.png" width="405" alt="Translations shown in place of their keys">
<img src="docs/screenshots/terminal.png" width="405" alt="The terminal under the text">
<br><sub>A made-up project.</sub>
</div>

## Speed

| | |
| --- | --- |
| CPU for a key press | 0.8 ms |
| From key to frame, at 120 Hz | 10 ms median, 10.7 ms p99 |
| Searching 1,979 files | 37 ms, first result after 17 ms |

### Compared with the Rust version

The first Bolt is a fork of Zed. The same files of a large Nuxt project, open in both for two minutes:

| | Bolt | Bolt in Rust |
| --- | --- | --- |
| Memory of the editor, without language servers | **71 MB** | 210 MB |
| Time to the window | **0.35 s** | 0.45 s |
| Time to quit | **0.1 s** | 0.25 s |
| Size of the app | **143 MB**, 120 of them language servers | 213 MB |
| Extensions, other themes | no | Zed's |
| License | MIT | GPL-3.0 |

Measured on one Apple Silicon Mac, one run each. How to repeat them: [notes/measure.md](notes/measure.md).

## Install

1. Install [Node](https://nodejs.org) if you don't have it: the language servers need it. nvm, fnm, Volta, mise, asdf and
   Homebrew are fine.
2. Download `Bolt.app.zip` from the [latest release](https://github.com/NicolaSpadari/bolt/releases/latest), open it and
   drag Bolt to Applications.
3. The app is signed but not notarized, so macOS blocks the first launch. Allow it with:

   ```sh
   xattr -dr com.apple.quarantine /Applications/Bolt.app
   ```

It replaces the Rust version, if you have it, but not its settings, which are in another format.

Links like `bolt://file/PATH:LINE:COL` open in the app.

## Shortcuts

Those of VS Code, where there is one:

| | | | |
| --- | --- | --- | --- |
| `⌘P` | Go to file | `⇧⌘P` | Commands |
| `⇧⌘F` | Search the project | `⌃⇧G` | Source Control |
| `⇧⌘O` | Symbols of the file | `⌘T` | Symbols of the project |
| `F12` | Definition | `F2` | Rename |
| `⌘.` | Quick fixes | `⇧⌥F` | Format |
| ``⌃` `` | Terminal | `⇧⌘R` | Tasks |
| `⌘D` | Next occurrence | `⌥Z` | Wrap long lines |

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

macOS on Apple Silicon only, and still young. There are no extensions and no debugger. Changes show inline, old
lines above the new ones: there is no view in two columns, and no merge editor in three panels. The whole list is in [PROGRESS.md](PROGRESS.md#known-limits).

## Development

It needs an Apple silicon Mac with macOS 15, Blood 0.0.28, the Xcode Command Line Tools and Node.

```sh
./script/vendor                       # tree-sitter and the grammars, at fixed commits
(cd servers && npm ci)                # the language servers
blood test
blood build bolt.main -o dist/bolt
./dist/bolt PROJECT_FOLDER FILE...    # from this folder, or with BOLT_HOME set to it
./script/bundle                       # dist/Bolt.app and its .zip, signed for this Mac or with the identity in BOLT_SIGN
./script/bolt PATH[:LINE[:COL]]       # opens in the running app, or starts it
```

`BOLT_CONFIG` and `BOLT_STATE` choose other folders for settings and sessions. What each source file does is in
[notes/map.md](notes/map.md), decisions and progress in [PROGRESS.md](PROGRESS.md).

## License

[MIT](LICENSE). The grammars and tree-sitter are MIT too. File icons: Material Icon Theme, Apache-2.0; interface icons:
Lucide, ISC; code font: Lilex, OFL; nesting rules: antfu, MIT. Their licenses are next to them in `assets/`.
