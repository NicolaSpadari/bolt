# Language servers: what the LSP client must do

Date 2026-12-29, Node 24.21, macOS. References: Bolt `crates/languages`, `crates/project`, the Zed extensions
(vue 0.4.1, php 0.5.4, html 0.3.2, scss 0.2.1, stylelint 3.2.0). Zed/Bolt code is GPL-3: behaviour is described, not copied.

**[RUN]** = driven over stdio by a Node script on a small Vue + TS sample (Vue 3.5, TS 6.0.3, ESLint 10.17, Tailwind 4.3.5,
@nuxt/ui 4.13). **[READ]** = only read in source or package files. Timings and memory are from that tiny sample.

## 1. Overview

| Server | Package (license) | Files | Sync | Diagnostics | Init | RSS |
|---|---|---|---|---|---|---|
| vue | `@vue/language-server` 3.4.5 (MIT) | vue | incremental | **pull only** | 0.3 s | 140 MB |
| vtsls | `@vtsls/language-server` 0.3.0 (MIT) | ts, tsx, js, jsx, **vue** | incremental | **push only** | 0.3 s | 690 MB with its 2 tsservers |
| eslint | vscode-eslint 3.0.24, GitHub (MIT) | ts, tsx, js, vue (+ json, yaml, md, html if wanted) | incremental | **pull only** | 0.1 s | 210 MB |
| tailwind | `@tailwindcss/language-server` 0.16.0 (MIT) | vue, html, css, ts, js, tsx, php | **full** | push | 0.2 s + 0.6 s project scan | 550 MB |
| css / scss / less | `vscode-langservers-extracted` 4.10.0 (MIT) | css, scss, less | incremental | pull | 0.1 s | 75 MB |
| json | same package | json, jsonc | incremental | pull | 0.2 s | 70 MB |
| html | `@zed-industries/vscode-langservers-extracted` 4.10.8 (MIT) | html | incremental | pull | 0.2 s | n/m |
| yaml | `yaml-language-server` 2.0.0 (MIT) | yaml | incremental | push | 0.4 s | 120 MB |
| stylelint | `@stylelint/language-server` 1.2.0 (MIT) | css (+ scss, vue by setting) | **full** | push | 0.2 s | 65 MB |
| intelephense | `intelephense` 1.18.5 (**proprietary**) | php | incremental | push | 0.2 s, then indexing | 275 MB |
| some-sass (optional) | `some-sass-language-server` 2.3.9 (MIT) | scss, sass | incremental | push | 0.1 s | n/m |

All rows [RUN], except licenses (npm metadata) and file lists (Bolt adapters). n/m = not measured.
The client needs **both** diagnostic models and **both** sync kinds: follow `textDocumentSync` (a number, or an object with `change`).

Launch: `node <script> --stdio`, cwd = workspace root.

| Server | Script, from the install dir |
|---|---|
| vue | `node_modules/@vue/language-server/bin/vue-language-server.js` |
| vtsls | `node_modules/@vtsls/language-server/bin/vtsls.js` |
| eslint | `--max-old-space-size=8192 vscode-eslint/server/out/eslintServer.js` (flag comes before the script) |
| tailwind | `node_modules/@tailwindcss/language-server/bin/tailwindcss-language-server` |
| css, json, html | `node_modules/<package>/bin/vscode-{css,json,html}-language-server` |
| yaml | `node_modules/yaml-language-server/bin/yaml-language-server` |
| stylelint | `node_modules/@stylelint/language-server/bin/stylelint-language-server.mjs` |
| intelephense | `node_modules/intelephense/lib/intelephense.js` |

Bolt keeps these installs on this machine: `~/Library/Application Support/Bolt/languages/<server>` and
`.../Bolt/extensions/work/{vue,html,scss,stylelint}` (npm layout). It prefers a binary on `PATH` for most of them.

**Root**: one instance per server per workspace folder, root = the opened folder [READ: no Bolt adapter here defines root
markers]. Inner projects are found by the servers: tsserver finds the nearest tsconfig, eslint the nearest config
(`workingDirectory: auto`), tailwind scans the folder for its CSS entry points.

**languageId**: `vue`, `typescript`, `typescriptreact`, `javascript`, `javascriptreact`, `css`, `scss`, `less`, `sass`, `html`,
`json`, `jsonc`, `yaml`, `php`, `blade`. Use the same id for every server on a file (Bolt does not: see 3.4).

## 2. Protocol base

Client capabilities used in all [RUN] tests; each one changes server behaviour:

```json
{"general":{"positionEncodings":["utf-16"]},
 "workspace":{"configuration":true,"workspaceFolders":true,"applyEdit":true,
  "didChangeConfiguration":{"dynamicRegistration":true},"didChangeWatchedFiles":{"dynamicRegistration":true},
  "diagnostics":{"refreshSupport":true},"workspaceEdit":{"documentChanges":true}},
 "window":{"workDoneProgress":true},
 "textDocument":{"synchronization":{"dynamicRegistration":true,"didSave":true},
  "completion":{"dynamicRegistration":true,"contextSupport":true,
   "completionList":{"itemDefaults":["commitCharacters","editRange","insertTextFormat","data"]},
   "completionItem":{"snippetSupport":true,"labelDetailsSupport":true,"insertReplaceSupport":true,"documentationFormat":["markdown"],
    "resolveSupport":{"properties":["documentation","detail","additionalTextEdits"]}}},
  "hover":{"contentFormat":["markdown"]},
  "codeAction":{"dynamicRegistration":true,"dataSupport":true,"isPreferredSupport":true,"resolveSupport":{"properties":["edit"]},
   "codeActionLiteralSupport":{"codeActionKind":{"valueSet":["","quickfix","refactor","source","source.fixAll","source.organizeImports"]}}},
  "formatting":{"dynamicRegistration":true},"rangeFormatting":{"dynamicRegistration":true},"onTypeFormatting":{"dynamicRegistration":true},
  "publishDiagnostics":{"relatedInformation":true,"versionSupport":true},
  "diagnostic":{"dynamicRegistration":true,"relatedDocumentSupport":true}}}
```

Rules that came out of the runs:
1. Answer `workspace/configuration` with **one entry per item**, looked up by dotted path (`vue.format.wrapAttributes`). Section
   `""` means the whole object (vtsls, eslint). Unknown section: `null`, except where section 6 says otherwise.
2. Always answer `client/registerCapability`, `window/workDoneProgress/create`, `workspace/diagnostic/refresh` with `null`.
   Tailwind registers completion only dynamically; yaml, stylelint, intelephense and eslint do so for formatting. A client that reads
   only `initialize` capabilities misses them.
3. `itemDefaults`: merge `editRange` and `data` into each item, `textEditText` replaces `label` as new text. Without this
   capability one Tailwind answer grows from 1.9 MB / 35 ms to 6.4 MB / 158 ms.
4. Edits can be `documentChanges` with a `version`: drop the edit if the buffer version differs.
5. An error from one server must never cancel the others (vtsls returns errors on purpose-less positions, see 3.4).
6. `didOpen` text and all positions are UTF-16 based.
7. Honour `didChangeWatchedFiles` registrations with string globs, absolute paths and directories (tailwind sends all three).
   Vue and intelephense register `**/*`: filter `.git`, `node_modules/.cache` and similar before sending.

## 3. Vue + vtsls

### 3.1 Roles [RUN]
The Vue server v3 has no TypeScript inside its requests: TS lives in vtsls, whose tsserver loads `@vue/typescript-plugin`.
**The .vue file is opened in both servers**, and the client carries tsserver calls from vue to vtsls.

| At cursor | vtsls | vue |
|---|---|---|
| `<script>` identifiers, members, auto-import | yes | empty |
| Template expression `{{ x }}`, `:a="x"`, `@click="x"` | yes | empty |
| Tag name `<Chi`, attribute, directive, prop, event | **error or empty** | yes, with component auto-import |
| `<style>` | **error** | yes |
| Hover script / expression | yes | null |
| Hover on a component tag | `import Child` | empty string |
| Hover on an HTML tag | TS type | HTML docs |
| Go to definition of a component | yes | empty |
| Type errors, unused hints | push (source `ts-plugin`, `ts` in .ts files) | - |
| CSS and template syntax errors | - | pull (sources `css`, `vue`) |
| Formatting | do not use for .vue | yes |

Answers are nearly disjoint, so merging is concatenation.

### 3.2 Install
- vue dir: `@vue/language-server@X`, `@vue/typescript-plugin@X` (**same version**), `typescript@6.0.3`. The server loads `typescript`
  through the classic JS API; npm `latest` is 7.x, which lacks it. Pin it, or pass `--tsdk=<dir>` with a `typescript.js` [READ].
- vtsls bundles TypeScript 5.9.3 and can use the project's copy (`autoUseWorkspaceTsdk`).
- A project on TypeScript 7 has no `tsserver.js`: vtsls falls back by itself to its bundled 5.9.3, even with `tsdk` set [RUN].
- **The user's Nuxt repos alias `typescript` to `typescript-native-bridge` (6.0.3-bridge, tsgo inside).** It ships `tsserver.js`; vtsls with
  the Vue plugin works on it: completion, diagnostics and forwarding identical in the sample [RUN].
- A work project in Vue 2.7: tried on one component on 2026-12-29 (26 s to the first answer on a busy machine): completions right, no false errors.

### 3.3 Sequence that worked [RUN]
`V` = vtsls, `U` = vue. `<caps>` = section 2. `>` client to server, `<` server to client. IDs are per connection.

```json
V> {"id":1,"method":"initialize","params":{"processId":1,"rootUri":"file:///p","capabilities":"<caps>","workspaceFolders":[{"uri":"file:///p","name":"p"}]}}
U> {"id":1,"method":"initialize","params":{"processId":1,"rootUri":"file:///p","capabilities":"<caps>","initializationOptions":{},"workspaceFolders":[{"uri":"file:///p","name":"p"}]}}
V> {"method":"initialized","params":{}}
U> {"method":"initialized","params":{}}
V< {"id":0,"method":"workspace/configuration","params":{"items":[{"section":""}]}}
V> {"id":0,"result":["<config of 3.4>"]}
U< {"id":0,"method":"client/registerCapability","params":{"registrations":[{"id":"a","method":"workspace/didChangeConfiguration","registerOptions":{}}]}}
U> {"id":0,"result":null}
U< {"id":1,"method":"workspace/configuration","params":{"items":[{"section":"http"}]}}
U> {"id":1,"result":[null]}
V> {"method":"textDocument/didOpen","params":{"textDocument":{"uri":"file:///p/src/App.vue","languageId":"vue","version":1,"text":"..."}}}
U> {"method":"textDocument/didOpen","params":{"textDocument":{"uri":"file:///p/src/App.vue","languageId":"vue","version":1,"text":"..."}}}
V< {"method":"$/progress","params":{"token":"t","value":{"kind":"begin","title":"Initializing 'tsconfig.json'"}}}
V< {"method":"$/progress","params":{"token":"t","value":{"kind":"end"}}}
V< {"method":"textDocument/publishDiagnostics","params":{"uri":"file:///p/src/App.vue","diagnostics":[{"code":2322,"source":"ts-plugin","severity":1,"message":"Type 'string' is not assignable to type 'number'."}]}}

script, after `user.value.`
V> {"id":2,"method":"textDocument/completion","params":{"textDocument":{"uri":"file:///p/src/App.vue"},"position":{"line":7,"character":11},"context":{"triggerKind":2,"triggerCharacter":"."}}}
V< {"id":2,"result":{"isIncomplete":false,"items":[{"label":"address","kind":5,"sortText":"11","filterText":".address","textEdit":{"range":{"start":{"line":7,"character":10},"end":{"line":7,"character":11}},"newText":".address"},"data":{"providerId":56,"index":0,"cacheId":2}}]}}
  (template `{{ user. }}` is the same request at another position, also to V: address, id, name)

template, tag `<Ch`
U> {"id":5,"method":"textDocument/completion","params":{"textDocument":{"uri":"file:///p/src/App.vue"},"position":{"line":13,"character":7},"context":{"triggerKind":1}}}
U< {"method":"tsserver/request","params":[[1,"_vue:projectInfo",{"file":"/p/src/App.vue","needFileNameList":false}]]}
V> {"id":3,"method":"workspace/executeCommand","params":{"command":"typescript.tsserverRequest","arguments":["_vue:projectInfo",{"file":"/p/src/App.vue","needFileNameList":false}]}}
V< {"id":3,"result":{"seq":0,"type":"response","command":"_vue:projectInfo","success":true,"body":{"configFileName":"/p/tsconfig.json","languageServiceDisabled":false}}}
U> {"method":"tsserver/response","params":[[1,{"configFileName":"/p/tsconfig.json","languageServiceDisabled":false}]]}
U< {"method":"tsserver/request","params":[[2,"_vue:getComponentNames",["/p/src/App.vue"]]]}
U> {"method":"tsserver/response","params":[[2,["Child","Teleport","Suspense"]]]}
  (then _vue:getElementNames, _vue:getAutoImportSuggestions the same way)
U< {"id":5,"result":{"isIncomplete":false,"items":[{"label":"Child","kind":6,"textEdit":{"range":{"start":{"line":13,"character":5},"end":{"line":13,"character":10}},"newText":"Child"}}]}}

diagnostics of the Vue server
U> {"id":9,"method":"textDocument/diagnostic","params":{"textDocument":{"uri":"file:///p/src/App.vue"}}}
U< {"id":9,"result":{"kind":"full","items":[]}}
```

### 3.4 Rules and pitfalls
**Forwarding** (`tsserver/request`, `tsserver/response` are notifications) [RUN]
- `params` is a **list of triples** `[[id, command, args]]`; answer `[[id, body]]`. A flat `[id, body]` makes the handler throw and hangs.
- `body` = `result.body` of the vtsls answer, not the whole result. Forward `args` untouched (object or array).
- **Always answer, `null` on failure or when vtsls is absent.** The server has no timeout: without an answer the completion never
  returned (30 s test limit). With `null` it degrades: 9 tag names instead of 187.
- The file must be open in vtsls before the call is forwarded, otherwise `projectInfo` fails and the answer is degraded.
- Requests may run in parallel; ids are matched, order is free.

**vtsls config** (answer to section `""`) [RUN; inlay hints and code lens READ]
```json
{"typescript":{"suggest":{"completeFunctionCalls":true},"tsserver":{"maxTsServerMemory":8192},"updateImportsOnFileMove":{"enabled":"never"}},
 "javascript":{"suggest":{"completeFunctionCalls":true},"updateImportsOnFileMove":{"enabled":"never"}},
 "vtsls":{"autoUseWorkspaceTsdk":true,"experimental":{"completion":{"enableServerSideFuzzyMatch":true,"entriesLimit":5000}},
  "typescript":{"format":{"indentSize":4,"tabSize":4,"convertTabsToSpaces":false}},
  "tsserver":{"globalPlugins":[{"name":"@vue/typescript-plugin","location":"<vue install dir>","languages":["vue"],
   "configNamespace":"typescript","enableForWorkspaceTypeScriptVersions":true}]}}}
```
- `location` = the directory whose `node_modules` holds the plugin (the server package dir works too).
- **`languages` must equal the languageId sent to vtsls.** Id `vue` with plugin `["vue.js"]`: no completion, no diagnostics, no visible error.
  Bolt sends `vue.js` on both sides because its vtsls adapter has no Vue id. Use `vue` everywhere.
- vtsls pulls configuration **once**, at startup, and it must contain the plugin. Later it uses the payload of
  `workspace/didChangeConfiguration` and merges it: send the changed keys with explicit values; a removed key keeps its old value.
- Bolt also enables all inlay hints and both code lenses here; both are optional.

**Completion** [RUN]
- After `.`, items have `filterText: ".address"` and an edit range that **includes the dot**. Filter with the text covered by the edit
  range, not with the word under the cursor.
- The first request while the project loads returned an **empty list, `isIncomplete: false`, no error**, ~0.3 s after open. Hold or repeat the request
  until the `$/progress` "Initializing" token ends; do not cache an empty answer.
- With `enableServerSideFuzzyMatch` identifier lists have `isIncomplete: true`: ask again at each keystroke (triggerKind 3).
- vtsls answers `-32603 Reduce of empty array` in tags, attributes and `<style>`: treat as empty, do not show or log as failure.
- Auto-import edits arrive only from `completionItem/resolve` (`additionalTextEdits`), for vtsls and for vue components. Resolve before accepting.
- Send a trigger-character request only to servers that list that character.

**Hover with verbosity** (Bolt feature) [RUN]. vtsls has no LSP field for it; call tsserver directly, 1-based line and UTF-16 offset:
```json
{"method":"workspace/executeCommand","params":{"command":"typescript.tsserverRequest","arguments":["quickinfo",{"file":"/p/src/App.vue","line":5,"offset":18,"verbosityLevel":1}]}}
```
Replace the body of the first code fence of the normal hover with `body.displayString`; `body.canIncreaseVerbosityLevel` tells if a "+" makes sense.
Needs TS >= 5.9; if empty keep the normal hover. `file` is a path, not a URI.

**Formatting**
- `use_on_type_format: false` for Vue: the server advertises on-type formatting on `;`, `}`, newline and Bolt found that it reindents `<script>`
  without its base indent [READ]. My two calls returned null, so not reproduced. Never call it for .vue.
- The user formats .vue with `source.fixAll.eslint`, not with the Vue formatter.

**Vue settings**: every section may be `null` [RUN]. Optional: `vue.inlayHints.{missingProps,destructuredProps}`, `vue.format.{template,script,style}.initialIndent`,
`vue.autoInsert.{dotValue,bracketSpacing}`, `vue.suggest.{componentNameCasing,propNameCasing}`, `vue.server.excludeStyleLanguages`.

**Auto insert** (optional) [RUN]: `volar/client/autoInsert` with `{textDocument, selection: <position after typing>, change: {rangeOffset, rangeLength, text}}`
returns a snippet string or null: `=` after an attribute gives `"$1"`, `>` gives `$0</p>`, and a ref gives `${1:.value}` if `vue.autoInsert.dotValue` is true.
Trigger characters are in `capabilities.experimental.autoInsertionProvider`.

**vtsls code actions** [RUN]: `source.fixAll.ts`, `source.addMissingImports.ts`, `source.removeUnused.ts` come with an edit; `source.organizeImports` comes
**without**, resolve it first (`codeAction/resolve`).

**Errors seen in the user's Bolt log** [READ]: "Could not find source file" from vtsls code actions, probably on a file just moved or removed. Swallow it.

## 4. ESLint

### 4.1 Install
Not on npm. Bolt downloads the source `github.com/microsoft/vscode-eslint/archive/refs/tags/release/3.0.24.tar.gz`, runs `npm install` and `npm run compile` [READ].
Slow, and needs dev dependencies: prefer to build once and ship `server/out` with its 4 runtime dependencies and the MIT notice.
ESLint itself is loaded from the project's `node_modules`.

### 4.2 Configuration: the server asks section `""` with `scopeUri` = the file, once per document [RUN]
```json
{"validate":"on","run":"onType","nodePath":null,"rulesCustomizations":[],"problems":{},"workingDirectory":{"mode":"auto"},
 "workspaceFolder":{"uri":"file:///p","name":"p"},"codeActionOnSave":{"enable":true},
 "codeAction":{"disableRuleComment":{"enable":true,"location":"separateLine"},"showDocumentation":{"enable":true}}}
```
- `null` or `{}` as answer makes every pull fail (`Cannot read properties of null`, `"path" argument must be of type string`).
  `nodePath: null` must be present.
- Allowed `workingDirectory`: `{"mode":"auto"|"location"}` or `{"directory":"...","!cwd":bool}`.

**useFlatConfig matrix** [RUN]

| Setting | ESLint 10 flat | ESLint 9.39 flat |
|---|---|---|
| both unset | works | works |
| `useFlatConfig: true` | works | works |
| `useFlatConfig: false` + `experimental: false` (user's Nuxt repos) | works, "Setting is ignored" | **zero diagnostics**, `eslint/noConfig` |
| `experimental.useFlatConfig: true` | **zero diagnostics**, only a log line (no `FlatESLint` class) | not run |

**Decided by the user (2026-12-29): both unset, modern flat config is the standard.** So: **leave both unset**. Never apply the user's `false` values globally: one of the work projects is on ESLint 9 with a flat config. This also narrows
an earlier note of the user: with 3.0.24 the breaking key is the experimental one, not `useFlatConfig: true`. Legacy cases [READ]:
ESLint 8.21-8.56 flat needs `experimental.useFlatConfig: true`; ESLint 9 with `.eslintrc*` needs `useFlatConfig: false`.
Honour project settings from `.zed/settings.json` (`lsp.eslint.settings`) over the defaults.

### 4.3 Sequence that worked [RUN]
```json
> {"id":1,"method":"initialize","params":{"rootUri":"file:///p","capabilities":"<caps>","workspaceFolders":[{"uri":"file:///p","name":"p"}]}}
< {"id":1,"result":{"capabilities":{"textDocumentSync":{"openClose":true,"change":2},"diagnosticProvider":{"identifier":"eslint","interFileDependencies":false,"workspaceDiagnostics":false},"codeActionProvider":{"codeActionKinds":["quickfix","source.fixAll.eslint"]}}}}
> {"method":"initialized","params":{}}
> {"method":"textDocument/didOpen","params":{"textDocument":{"uri":"file:///p/src/lint.ts","languageId":"typescript","version":1,"text":"let a = 1;\n"}}}
> {"id":2,"method":"textDocument/diagnostic","params":{"textDocument":{"uri":"file:///p/src/lint.ts"}}}
< {"id":0,"method":"workspace/configuration","params":{"items":[{"scopeUri":"file:///p/src/lint.ts","section":""}]}}
> {"id":0,"result":["<config of 4.2>"]}
< {"method":"eslint/status","params":{"uri":"file:///p/src/lint.ts","state":1,"validationTime":571}}
< {"id":2,"result":{"kind":"full","items":[{"source":"eslint","code":"prefer-const","severity":1,"message":"'a' is never reassigned. Use 'const' instead."}]}}
> {"id":3,"method":"textDocument/codeAction","params":{"textDocument":{"uri":"file:///p/src/lint.ts"},"range":{"start":{"line":0,"character":0},"end":{"line":1,"character":0}},"context":{"diagnostics":[],"only":["source.fixAll.eslint"],"triggerKind":2}}}
< {"id":3,"result":[{"title":"Fix all fixable ESLint issues","kind":"source.fixAll.eslint","edit":{"documentChanges":[{"textDocument":{"uri":"file:///p/src/lint.ts","version":1},"edits":[{"range":{"start":{"line":0,"character":0},"end":{"line":0,"character":2}},"newText":"cons"}]}]}}]
```
First pull 0.4-0.7 s (loads ESLint and plugins), next ones 3-40 ms. The same flow on a .vue file (languageId `vue`) returned 10 problems and an 11-edit fix.

### 4.4 Custom messages

| Method | Kind | Answer |
|---|---|---|
| `eslint/status` | notification `{uri, state: 1 ok / 2 warn / 3 error, validationTime?}` | status icon or ignore; Bolt only logs it |
| `eslint/noConfig` | request `{message, document}` | `{}` [RUN] |
| `eslint/noLibrary` | request `{source}` | `{}`; tell the user ESLint is not installed |
| `eslint/openDoc` | request `{url}` | open the browser, answer `{}` [RUN] |
| `eslint/probeFailed` | request `{textDocument}` | `null` |
| `eslint/exitCalled`, `eslint/showOutputChannel` | notification | log |

States 1 and 2 seen [RUN]; 3 and rows without a tag [READ].

### 4.5 Updates [RUN]
- The server registers **no file watcher**. The client must watch `eslint.config.{js,mjs,cjs,ts,mts,cts}`, `.eslintrc*`, `.eslintignore`, `package.json` and send
  `workspace/didChangeWatchedFiles`; the server then sends `workspace/diagnostic/refresh` and the client pulls all open files again.
- Settings are cached per document: after a change send `workspace/didChangeConfiguration` (`{"settings":{}}` is enough, it asks again).
  This works only if `didChangeConfiguration.dynamicRegistration` was declared.
- Pull on open, after each change (debounce 200-300 ms), on save and on refresh.

### 4.6 Fix all on save
1. If the project asks for it (`formatter.code_action: "source.fixAll.eslint"` and `format_on_save: "on"`), flush pending `didChange`.
2. Send the code action request of 4.3 to eslint **only**, `diagnostics: []`. **The document must have been pulled at least once since it was
   opened**, otherwise the answer is an empty list and nothing is fixed [RUN]. After that, un-pulled changes are fine: the edit is computed on the latest text [RUN].
3. Check `version`, apply the edits as one undo step, send `didChange`, write the file, send `didSave`. Timeout about 2 s, then save unformatted and say so.
- Kind matters: `source.fixAll.eslint` returns an **edit**; plain `source` and quickfixes return a **command** (`eslint.applyAllFixes`, `eslint.applySingleFix`...)
  that must be run with `workspace/executeCommand` and comes back as `workspace/applyEdit` [RUN].
- `eslint.format: true` registers `textDocument/formatting` per file (same edits). Not needed; keep one path.
- The user's repos set this formatter also for JSON, YAML, Markdown, HTML, TOML. Bolt attaches eslint only to TS, TSX, JS, Vue, Svelte, so there it is a no-op [READ].
  To make it work, open those files in the eslint server too (languages covered by the project's config).

## 5. Tailwind

- `initializationOptions`: `{"provideFormatter":true}` in Bolt; no effect seen.
- Asks sections `editor` and `tailwindCSS` [RUN]. Zed's `lsp.tailwindcss-language-server.settings` **is the content of `tailwindCSS`**: wrap it.
```json
{"tailwindCSS":{"emmetCompletions":true,"classAttributes":["class","ui"],
  "includeLanguages":{"html":"html","css":"css","javascript":"javascript","typescript":"typescript","typescriptreact":"typescriptreact"},
  "experimental":{"classRegex":[["ui:\\s*{([^)]*)\\s*}","(?:'|\"|`)([^']*)(?:'|\"|`)"]]}},"editor":{"tabSize":4}}
```
- For Nuxt UI, `classAttributes: ["class","ui"]` is what gives completion in `:ui="{ base: '...' }"` and `ui="..."`; without it both return 0 items [RUN].
  The user's `classRegex` covers `ui: { ... }` objects in script. languageId `vue` works without `includeLanguages`.
- **Every completion returns the full class list: 28,147 items, 1.9 MB, `isIncomplete: false`**, whatever the prefix [RUN]. Ask once per class token, keep the list, filter
  locally; ask again when the token starts or a variant (`md:`) is typed. Parse off the UI thread, resolve only the selected item.
- Order by `sortText`; variants come first (`*:`), so prefix filtering must run before showing. Colours: `kind: 16`, hex in `documentation`.
- `textDocument/documentColor` gives swatches. Hover returns `{language:"css", value}`, the old MarkedString form: support it.
- Diagnostics by push (`cssConflict`, source `tailwindcss`). v4 projects are found from the CSS entry with `@import "tailwindcss"`, themes of `@nuxt/ui` included [RUN].
- Custom notifications to ignore: `@/tailwindCSS/projectInitialized` (seen), `@/tailwindCSS/clearColors` (in Bolt's log).
- On CSS the user disables the css server and keeps tailwind (`["tailwindcss-language-server","!vscode-css-language-server"]`), because of `@theme`, `@apply`.

## 6. The others [RUN unless marked]

**css, scss, less**: `initializationOptions {"provideFormatter":true}`, otherwise there is no formatting. Asks section = languageId with `scopeUri`. Answer
`{"lint":{}}`, **never `null`** (a null css section broke linting inside html with `Cannot read properties of null (reading 'validProperties')`). Pull. One process serves the three languages.

**html**: `{"provideFormatter":true,"embeddedLanguages":{"css":true,"javascript":true}}`. Asks `css`, `html`, `javascript`, `js/ts`: answer
`{"css":{"lint":{}},"html":{},"javascript":{},"js/ts":{}}`. Use the **@zed-industries 4.10.8** build: in the plain 4.10.0 the TS libs are missing and `document.` completes
2 items instead of 269. The @zed-industries package contains only the html server (its css script crashes with a missing module, and `lib/` is absent), so both packages are needed.

**json**: `{"provideFormatter":true,"handledSchemaProtocols":["file"]}`. It did not pull configuration: **push** it with `didChangeConfiguration`:
```json
{"settings":{"json":{"validate":{"enable":true},"format":{"enable":true},"schemas":[{"fileMatch":["package.json"],"url":"sample://pkg.json"}]}}}
```
- With `handledSchemaProtocols` as above the server asks the client for other schemas: request `vscode/content` with params `["<url>"]`, result = the schema **as a string**.
  This allows an offline cache. Without that option it downloads by itself [READ].
- Useful schemas: package.json, tsconfig (from schemastore.org). languageId `jsonc` allows comments. Completion `filterText` can carry quotes: strip them [READ].

**yaml**: no init options. Asks `yaml`, `http`, `[yaml]`, `editor`, `yaml.format`. Config:
```json
{"yaml":{"format":{"enable":true},"validate":true,"schemaStore":{"enable":true}},"[yaml]":{"editor.tabSize":2},"redhat":{"telemetry":{"enabled":false}}}
```
Push; formatting registered dynamically. `schemaStore` downloads from the network (disabled in my run).

**stylelint**: asks `stylelint` with `scopeUri`; `null` works. Loads stylelint from the project. **Default `validate` is only `["css","postcss"]`**: set
`{"stylelint":{"validate":["css","scss","vue"],"snippet":["css","scss","vue"]}}` for the rest (css and scss run, vue READ). Bolt's extension passes the raw user settings, so there the user must
write the `stylelint` wrapper. Push diagnostics, source `Stylelint`. Fix on save: `source.fixAll.stylelint`, returns an edit. A broken `package.json` in the tree stops config search.
None of the checked repos has stylelint: start it only if a config or the dependency exists.

**intelephense**: `{"storagePath":"<cache dir>","globalStoragePath":"<cache dir>","clearCache":false}` plus `licenceKey` if owned [READ]. Asks section `intelephense`; answer the settings object:
`{"files":{"maxSize":1000000},"telemetry":{"enabled":false}}`. Push diagnostics, codes `P1013` etc. Formatting registered dynamically.
- **License**: proprietary, personal, not open source. Do not bundle it with an MIT editor: download it from npm on the user's machine, on demand.
- Premium only: rename, folding, implementations, type definition, declaration, code actions, code lens, inlay hints; these capabilities come back `false`.
- Indexes the whole workspace at start (custom notifications `indexingStarted` / `indexingEnded` [READ]).
- **PHP is out of scope for now (user, 2026-12-29).** On macOS Bolt's default PHP server is **phpactor** (MIT [READ], a PHAR that needs PHP), not intelephense; intelephense is the default only on Windows.

**some-sass**: `$variables` and `@use` across files; asks `somesass`, `editor`. Bolt runs it next to the css server for SCSS and both report the same `unknownProperties` problems. Skip it at first.

## 7. Several servers on one file

| File | Servers, in priority order |
|---|---|
| .vue | vue, vtsls, eslint, tailwind (stylelint if configured) |
| .ts .js .tsx | vtsls, eslint, tailwind (only if class strings matter in the project) |
| .css | tailwind if the project uses it, otherwise css; stylelint |
| .scss | css, stylelint |
| .html | html, tailwind |
| .json .yaml | json / yaml, eslint if the project formats them with it |
| .php | intelephense or phpactor |

- **Completion**: ask in parallel all servers that list the trigger character (all of them for manual or word completion). Show the first answer, add later ones without moving
  the selection. Concatenate; remove duplicates only if label, kind and new text are equal. Order by local match score, then server priority, then `sortText`
  (compare it **only inside one server**). Keep the server id on each item for resolve and command. Track `isIncomplete` per server and ask again only that one.
- **Hover**: concatenate non-empty blocks in priority order, a rule between them; drop empty strings (vue returns `value: ""`). Put diagnostics first.
- **Diagnostics**: store by (server, uri, push or pull); replace only that slot; show the union. Do not remove duplicates across servers, except exact ones (range, code, message).
  `unnecessary` / `deprecated` tags become dim / strikethrough and stay out of the problem count (vtsls hints, severity 4). `unchanged` pull reports keep the old slot. Clear a server's slots when it stops.
- **Definition, references**: union by uri and range. For .vue vtsls has the answer.
- **Rename**: one server only, vtsls for symbols; vue as fallback when `prepareRename` fails.
- **Code actions**: union, grouped by server; pass each server only its own diagnostics. **Formatting**: exactly one server or code action, from settings; never vtsls or vue plus eslint.
- **Semantic tokens**: first server with a non-empty answer. **Document symbols, folding**: vue for .vue.

## 8. Lazy start

| When | Start |
|---|---|
| First .ts/.js/.vue file | vtsls (project load is the longest wait) |
| First .vue file | vue; it needs vtsls, so start both in parallel |
| After first paint of the first supported file, only if eslint is in `node_modules` | eslint |
| First completion or hover inside a class attribute, or the first CSS file, only if tailwind is a dependency | tailwind (0.6-1.8 s to the first answer, 550 MB). Start it at idle time after opening a .vue if swatches or conflicts are wanted |
| First file of that type | css, html, json, yaml, intelephense |
| Config present | stylelint |

Buffer document events before `initialized`: at start send `didOpen` with the current text, not a replay. Stop a server some minutes after its last document closes (not vtsls while a .vue is open).
TypeScript drops a project without open files when a file of another project opens, and reads it all again later: 9.5 s on a large Nuxt project, after a file of `server/`.
So the last file closed of each project stays open in vtsls (`Server.keep`; `projectInfo` tells the project), until it changes on disk: 0.1 s [RUN]. Zed and VS Code just close.
Shutdown: `shutdown`, `exit`, then kill after about 1 s. vtsls has 2 child tsservers: check that they are gone when killing.
After a crash restart with a delay, at most about 5 times; then answer pending `tsserver/request` calls with `null`.

## 9. Not verified
Vue 2.7; real size projects; pug and JSX in Vue; Windows and Linux; phpactor; intelephense with a key; stylelint on .vue; json and yaml schema download; the on-type formatting defect of Vue.

## TypeScript: memory and engines, tried on 2026-12-29 [RUN]
On a large Nuxt project (4,914 files), three files open, one run each. Total is all the processes of the TypeScript server; the Vue server is not in it.

| Engine | Total | Main process | Ready | Later completions |
|---|---|---|---|---|
| vtsls with its own TypeScript 5.9.3 (what we run) | 2.7 GB | 2.2 GB | 7.4 s | 0.2 s |
| the same without the syntax server and the typings | 2.4 GB | 2.2 GB | 7.9 s, and the first hover takes as long | 0.2 s |
| the same with 1,536 MB at most | dies | | | |
| vtsls with the project's typescript-native-bridge | 3.6 GB | 3.1 GB | 5.4 s | 0.4 s |
| TypeScript 7.1.2 (`tsc --lsp`) with `@vue/content-mapper` 4.0.0-alpha.20 | 2.0 GB | 1.7 GB | 2.8 s | 0.5 s |
| the same with `GOGC=40` | 1.6 GB | 1.3 GB | 3.0 s | 0.5 s |

- The mapper needs a `contentMappers` in the tsconfig, `initializationOptions.runExternalCode`, and an `include` without `node_modules`. It was tried on a copy: a project on
  TypeScript 6 must not be changed for the editor.
- Version 4 is strict with templates: 190 errors on a large Nuxt project that its own check doesn't ask for.
- `smolcars/bloody-tsc` is TypeScript 7.1.2 translated to Blood, MIT and Apache 2.0, with a language server and the code of the mappers. Not tried.
