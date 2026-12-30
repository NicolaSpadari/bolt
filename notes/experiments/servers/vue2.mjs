import { Server, S, NM, uri, sleep, labels, dg, pos, killAll } from './lsp.mjs'
import { readFileSync, writeFileSync } from 'node:fs'
const mode = process.argv[2], P = process.env.PROJ ?? `${S}/proj`
const conf = { typescript: { tsdk: process.env.TSDK }, vtsls: { autoUseWorkspaceTsdk: process.env.WSTS !== '0', tsserver: { globalPlugins: [{ name: '@vue/typescript-plugin', location: `${S}/srv`, languages: ['vue'], configNamespace: 'typescript', enableForWorkspaceTypeScriptVersions: true }] } } }
const v = new Server('vtsls', [`${NM}/@vtsls/language-server/bin/vtsls.js`, '--stdio'], { cwd: P, config: () => conf })
const n = []
const u = new Server('vue', [`${NM}/@vue/language-server/bin/vue-language-server.js`, '--stdio'], { cwd: P, handlers: { 'tsserver/request': async p => { for (const [id, c, a] of p) { n.push(c); if (mode === 'noforward') continue; let r; if (mode !== 'null') try { r = await v.request('workspace/executeCommand', { command: 'typescript.tsserverRequest', arguments: [c, a] }) } catch (e) { r = null; n.push('ERR ' + e.message.slice(0, 120)) }
  u.notify('tsserver/response', mode === 'flat' ? [id, r?.body ?? null] : [[id, r?.body ?? null]]) } } } })
await Promise.all([v.init(undefined, P), u.init({}, P, mode === 'nopull' ? { diagnostic: undefined } : undefined)])
const f = `${P}/src/App.vue`, text = readFileSync(f, 'utf8')
if (mode !== 'noopen') v.open(f, 'vue')
u.open(f, 'vue')
await sleep(1500)
const T = async (n, p) => { const t = Date.now(); try { const r = await p(); console.log(n, `[${Date.now() - t}ms]`, r) } catch (e) { console.log(n, 'ERR', e.message) } }
await T('tag', async () => labels(await u.at('completion', f, ...pos(text, '<Child  ', 3), { context: { triggerKind: 1 } }), 5))
if (mode === 'recover') { n.length = 0 }
await T('vtsls tpl', async () => labels(await v.at('completion', f, ...(p => [p[0], p[1] - 1])(pos(text, '{{ user. ')), { context: { triggerKind: 1 } }), 5))
if (mode === 'late') { }
if (mode === 'attrs') {
  const l = await u.at('completion', f, ...pos(text, '<Child  ', 7), { context: { triggerKind: 1 } })
  console.log(l.items.map(i => i.label).join(' '))
  console.log(JSON.stringify(l.items.find(i => i.label.includes('title'))))
  const l2 = await u.at('completion', f, ...pos(text, '<Child :', 8), { context: { triggerKind: 2, triggerCharacter: ':' } })
  console.log(labels(l2, 30))
  // auto insert: type `=` after an attribute, `}`, and .value
  const g = `${P}/src/Auto.vue`; const src = `<script setup lang="ts">\nimport { ref } from 'vue'\nconst count = ref(1)\nconsole.log(count)\n</script>\n\n<template>\n  <div class></div>\n  <p>\n</template>\n`
  v.open(g, 'vue', src); u.open(g, 'vue', src); await sleep(500)
  const auto = async (needle, off, ins, ver) => { const p = pos(src, needle, off); const c = [{ range: { start: { line: p[0], character: p[1] }, end: { line: p[0], character: p[1] } }, text: ins }]; v.change(g, ver, c); u.change(g, ver, c); const r = await u.request('volar/client/autoInsert', { textDocument: { uri: uri(g) }, selection: { line: p[0], character: p[1] + ins.length }, change: { rangeOffset: src.indexOf(needle) + off, rangeLength: 0, text: ins } }); const c2 = [{ range: { start: { line: p[0], character: p[1] }, end: { line: p[0], character: p[1] + ins.length } }, text: '' }]; v.change(g, ver + 1, c2); u.change(g, ver + 1, c2); return JSON.stringify(r) }
  await T('auto =', () => auto('<div class', 10, '=', 2)); await T('auto >', () => auto('<p', 2, '>', 4)); await T('auto .value', () => auto('log(count', 9, 't', 6))
  await T('ontype', async () => JSON.stringify(await u.at('onTypeFormatting', g, 3, 0, { ch: '\n', options: { tabSize: 4, insertSpaces: false } })))
  await T('codeAction vtsls wrong import', async () => JSON.stringify((await v.request('textDocument/codeAction', { textDocument: { uri: uri(f) }, range: { start: { line: 6, character: 6 }, end: { line: 6, character: 11 } }, context: { diagnostics: v.diags.get(uri(f))?.diagnostics ?? [], only: ['quickfix'] } }))?.map(a => [a.title, a.kind, !!a.edit, !!a.data])).slice(0, 700))
  await T('inlay vue', async () => JSON.stringify(await u.request('textDocument/inlayHint', { textDocument: { uri: uri(f) }, range: { start: { line: 0, character: 0 }, end: { line: 20, character: 0 } } })).slice(0, 300))
  await T('css diag via pull', async () => { const c = src + '\n<style>\n.a { colr: red; }\n</style>\n'; u.notify('textDocument/didClose', { textDocument: { uri: uri(g) } }); u.open(g, 'vue', c); const r = await u.pull(g); return JSON.stringify([r.kind, dg(r.items)]) })
}
await sleep(1200)
console.log('vtsls push', dg(v.diags.get(uri(f))?.diagnostics)); console.log('vue push', u.diags.has(uri(f)), 'provider', JSON.stringify(u.caps.diagnosticProvider))
console.log('req', n.slice(0, 8).join(','), '| logs', JSON.stringify([...v.log, ...u.log].filter(l => !/Falling|Forking|Starting/.test(l[1]))).slice(0, 900))
await Promise.all([v.stop(), u.stop()]); killAll(); process.exit(0)
