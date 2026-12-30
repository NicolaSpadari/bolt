import { Server, S, NM, uri, sleep, labels, items, dg, pos, killAll } from './lsp.mjs'
import { readFileSync } from 'node:fs'
const LANG = process.env.LANGID ?? 'vue', PLUG = process.env.PLUG ?? 'vue'
const conf = { typescript: { tsdk: process.env.TSDK ?? undefined, suggest: { completeFunctionCalls: true }, tsserver: { maxTsServerMemory: 8192 } }, javascript: {}, vtsls: { autoUseWorkspaceTsdk: process.env.WSTS !== '0', experimental: { completion: { enableServerSideFuzzyMatch: true, entriesLimit: 5000 } }, tsserver: { globalPlugins: [{ name: '@vue/typescript-plugin', location: process.env.LOC ?? `${NM}/@vue/language-server`, languages: [PLUG], configNamespace: 'typescript', enableForWorkspaceTypeScriptVersions: true }] } } }
const get = s => !s ? conf : s.split('.').reduce((o, k) => o?.[k], conf)
const asked = {}
const v = new Server('vtsls', [`${NM}/@vtsls/language-server/bin/vtsls.js`, '--stdio'], { config: s => ((asked.vtsls ??= new Set).add(s), get(s)) })
let fwd = [], raw
const u = new Server('vue', [`${NM}/@vue/language-server/bin/vue-language-server.js`, '--stdio', ...(process.env.VTSDK ? ['--tsdk=' + process.env.VTSDK] : [])], { config: s => ((asked.vue ??= new Set).add(s), null), handlers: { 'tsserver/request': async p => {
  raw ??= p
  for (const [id, command, args] of p) {
    const t = Date.now()
    let r, e; try { r = await v.request('workspace/executeCommand', { command: 'typescript.tsserverRequest', arguments: [command, args] }) } catch (x) { e = x.message }
    fwd.push([command, e ?? (r?.body === undefined ? 'nobody' : 'ok'), Date.now() - t])
    u.notify('tsserver/response', [[id, r?.body ?? null]])
  }
} } })
const t0 = Date.now()
const [ri, vi] = await Promise.all([v.init(process.env.INITOPT ? conf : undefined), u.init({})])
console.log('init ms', Date.now() - t0)
if (process.env.CAPS) { console.log('VTSLS', JSON.stringify(ri.capabilities)); console.log('VUE', JSON.stringify(vi.capabilities), JSON.stringify(vi.serverInfo)) }
const f = `${S}/proj/src/App.vue`, text = readFileSync(f, 'utf8')
v.notify('workspace/didChangeConfiguration', { settings: process.env.PUSH ? conf : {} })
v.open(f, LANG); u.open(f, 'vue')
const T = async (n, p) => { const t = Date.now(); try { const r = await p(); console.log(n, `[${Date.now() - t}ms]`, r) } catch (e) { console.log(n, 'ERR', e.message) } }
if (process.env.WAIT) await sleep(+process.env.WAIT)
const s = pos(text, 'user.value.'), t = pos(text, '{{ user. '); t[1] -= 1
const attr = pos(text, '<Child  ', 7), tag = pos(text, '<Child  ', 3), css = pos(text, 'color: ', 7, text.indexOf('<style'))
for (const [n, p, x] of [['script user.value.', s, '.'], ['template user.', t, '.'], ['template attr <Child |', attr, ' '], ['tag <Ch|', tag], ['style color: |', css]])
  for (const srv of [v, u]) await T(`${srv.name} ${n}`, async () => labels(await srv.at('completion', f, ...p, { context: x ? { triggerKind: 2, triggerCharacter: x } : { triggerKind: 1 } }), 14))
for (const srv of [v, u]) await T(`${srv.name} attr invoked`, async () => labels(await srv.at('completion', f, ...attr, { context: { triggerKind: 1 } }), 14))
await T('script again .', async () => labels(await v.at('completion', f, ...s, { context: { triggerKind: 2, triggerCharacter: '.' } }), 14))
await T('script invoked', async () => labels(await v.at('completion', f, ...s, { context: { triggerKind: 1 } }), 14))
await T('vtsls hover script', async () => JSON.stringify((await v.at('hover', f, ...pos(text, 'const us')))?.contents))
await T('vue hover script', async () => JSON.stringify((await u.at('hover', f, ...pos(text, 'const us')))?.contents))
await T('vtsls hover tpl', async () => JSON.stringify((await v.at('hover', f, ...pos(text, ':title="us')))?.contents))
await T('vue hover tpl', async () => JSON.stringify((await u.at('hover', f, ...pos(text, ':title="us')))?.contents))
await T('vue hover tag', async () => JSON.stringify((await u.at('hover', f, ...pos(text, '<Ch')))?.contents))
await T('vtsls hover tag', async () => JSON.stringify((await v.at('hover', f, ...pos(text, '<Ch')))?.contents))
await sleep(2500)
console.log('vtsls push', v.diags.get(uri(f))?.version, dg(v.diags.get(uri(f))?.diagnostics))
console.log('vue push', u.diags.get(uri(f))?.version, dg(u.diags.get(uri(f))?.diagnostics))
await T('vue pull', async () => dg((await u.pull(f)).items))
await T('vtsls pull', async () => dg((await v.pull(f)).items))
for (const srv of [v, u]) await T(`${srv.name} definition Child`, async () => JSON.stringify(await srv.at('definition', f, ...pos(text, '<Ch'))).slice(0, 300))
await T('quickinfo v1', async () => { const p = pos(text, 'makeUs'); const r = await v.request('workspace/executeCommand', { command: 'typescript.tsserverRequest', arguments: ['quickinfo', { file: f, line: p[0] + 1, offset: p[1] + 1, verbosityLevel: 1 }] }); return JSON.stringify(r?.body ?? r) })
await T('incremental', async () => { const p = pos(text, 'user.value.'); for (const x of [v, u]) x.change(f, 2, [{ range: { start: { line: p[0], character: p[1] }, end: { line: p[0], character: p[1] } }, text: 'address.' }]); return labels(await v.at('completion', f, p[0], p[1] + 8, { context: { triggerKind: 2, triggerCharacter: '.' } })) })
await T('format vue', async () => JSON.stringify(await u.request('textDocument/formatting', { textDocument: { uri: uri(f) }, options: { tabSize: 2, insertSpaces: true } })).slice(0, 500))
await T('ontype vue', async () => JSON.stringify(await u.at('onTypeFormatting', f, ...pos(text, 'makeUser(1))'), { ch: '\n', options: { tabSize: 2, insertSpaces: true } })).slice(0, 300))
await T('semantic', async () => { const r = await u.request('textDocument/semanticTokens/full', { textDocument: { uri: uri(f) } }); return r?.data?.length })
console.log('raw first tsserver/request', JSON.stringify(raw)); console.log('forwarded', JSON.stringify(fwd))
console.log('asked', Object.entries(asked).map(([k, x]) => k + ': ' + [...x].join(',')))
console.log('registered', JSON.stringify([v, u].map(x => [x.name, x.registered.map(r => r.method)])))
console.log('log', JSON.stringify([...v.log, ...u.log]).slice(0, 1500))
await Promise.all([v.stop(), u.stop()]); killAll(); process.exit(0)
