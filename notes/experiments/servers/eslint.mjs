import { Server, S, uri, sleep, dg, killAll } from './lsp.mjs'
import { readFileSync } from 'node:fs'
import { createRequire } from 'node:module'
const variant = process.argv[2] ?? 'user', P = process.env.PROJ ?? `${S}/proj`
const base = { validate: 'on', rulesCustomizations: [], run: 'onType', nodePath: null, workingDirectory: { mode: 'auto' }, workspaceFolder: { uri: uri(P), name: 'proj' }, problems: {}, codeActionOnSave: { enable: true }, codeAction: { disableRuleComment: { enable: true, location: 'separateLine' }, showDocumentation: { enable: true } } }
const conf = { user: { ...base, useFlatConfig: false, experimental: { useFlatConfig: false } }, unset: base, flat: { ...base, useFlatConfig: true }, exp: { ...base, experimental: { useFlatConfig: true } }, format: { ...base, format: true }, minimal: {}, null: null, probe: { ...base, validate: 'probe' }, norc: { ...base, codeActionOnSave: {} } }[variant]
const seen = []
const h = m => p => { seen.push([m, p]); return m === 'eslint/noConfig' || m === 'eslint/noLibrary' ? {} : m === 'eslint/openDoc' ? {} : undefined }
const asked = []
const e = new Server('eslint', [`${S}/veslint/server/out/eslintServer.js`, '--stdio'], { cwd: P, config: (s, u) => (asked.push([s, u?.split('/').at(-1)]), conf), handlers: Object.fromEntries(['eslint/status', 'eslint/noConfig', 'eslint/noLibrary', 'eslint/openDoc', 'eslint/probeFailed', 'eslint/exitCalled', 'eslint/showOutputChannel'].map(m => [m, h(m)])) })
const r = await e.init(undefined, P)
if (process.argv[3] === 'caps') console.log(JSON.stringify(r))
const T = async (n, p) => { const t = Date.now(); try { const x = await p(); console.log(n, `[${Date.now() - t}ms]`, x) } catch (x) { console.log(n, 'ERR', x.message) } }
const f = `${P}/src/lint.ts`, text = readFileSync(f, 'utf8'), g = `${P}/src/App.vue`
e.open(f, 'typescript', text)
if (process.argv[3] === 'delay') await sleep(1500)
const td = { textDocument: { uri: uri(f) } }, full = { start: { line: 0, character: 0 }, end: { line: 3, character: 0 } }
let diags = []
await T('pull', async () => { const x = await e.pull(f); diags = x.items; return [x.kind, ...dg(x.items)] })
if (process.argv[3] !== 'short') {
  await T('fixAll', async () => JSON.stringify(await e.request('textDocument/codeAction', { ...td, range: full, context: { diagnostics: [], only: ['source.fixAll.eslint'], triggerKind: 2 } })))
  await T('quickfix', async () => JSON.stringify((await e.request('textDocument/codeAction', { ...td, range: { start: { line: 0, character: 0 }, end: { line: 0, character: 10 } }, context: { diagnostics: diags.slice(0, 2), only: ['quickfix'] } })).map(a => [a.title, a.kind, a.command?.command, !!a.edit])))
  await T('exec applyAllFixes', async () => { const x = await e.request('workspace/executeCommand', { command: 'eslint.applyAllFixes', arguments: [{ uri: uri(f), version: 1 }] }); return JSON.stringify([x, e.edits]) })
  await T('change+pull', async () => { e.change(f, 2, [{ range: { start: { line: 0, character: 0 }, end: { line: 0, character: 3 } }, text: 'const' }]); return dg((await e.pull(f)).items) })
  await T('fixAll without pull after change', async () => { e.change(f, 3, [{ range: { start: { line: 2, character: 0 }, end: { line: 2, character: 0 } }, text: 'let q = 2;\n' }]); return JSON.stringify(await e.request('textDocument/codeAction', { ...td, range: full, context: { diagnostics: [], only: ['source.fixAll.eslint'] } })) })
  await T('vue pull', async () => { e.open(g, 'vue'); return dg((await e.pull(g)).items) })
  await T('formatting', async () => JSON.stringify(await e.request('textDocument/formatting', { ...td, options: { tabSize: 2, insertSpaces: true } })))
  await T('openRuleDoc', async () => { await e.request('workspace/executeCommand', { command: 'eslint.openRuleDoc', arguments: [{ uri: uri(f), version: 3, ruleId: 'prefer-const' }] }); return JSON.stringify(seen.filter(x => x[0] === 'eslint/openDoc')) })
}
await sleep(300)
console.log('push?', e.diags.size, 'asked', JSON.stringify(asked.slice(0, 6)), 'reg', e.registered.map(r => r.method + ' ' + JSON.stringify(r.registerOptions)))
console.log('custom', JSON.stringify(seen.slice(0, 6))); console.log('log', JSON.stringify(e.log).slice(0, 1300))
await e.stop(); killAll(); process.exit(0)
