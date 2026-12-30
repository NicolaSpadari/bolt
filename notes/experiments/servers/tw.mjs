import { Server, S, NM, uri, sleep, labels, items, dg, pos, killAll } from './lsp.mjs'
import { readFileSync } from 'node:fs'
const P = `${S}/proj`, mode = process.argv[2]
const tail = { user: { experimental: { classRegex: [['ui:\\s*{([^)]*)\\s*}', "(?:'|\"|`)([^']*)(?:'|\"|`)"]] }, classAttributes: ['class', 'ui'] }, better: { classAttributes: ['class', 'ui'], experimental: { classRegex: [['\\bui\\s*[=:]\\s*["{]([\\s\\S]*?)}', "['\"`]([^'\"`]*)['\"`]"]] } }, none: {}, null: null }[mode]
const conf = tail && { tailwindCSS: { emmetCompletions: true, includeLanguages: { vue: 'html' }, ...tail }, editor: { tabSize: 2 } }
const asked = [], cust = []
const names = ['projectInitialized', 'clearColors', 'projectDetails', 'projectReset', 'projectsDestroyed', 'error', 'warn', 'info', 'documentReady']
const t0 = Date.now()
const s = new Server('tailwind', [`${NM}/@tailwindcss/language-server/bin/tailwindcss-language-server`, '--stdio'], { config: (x, u) => { asked.push(x); return conf?.[x] ?? null }, handlers: Object.fromEntries(names.map(n => ['@/tailwindCSS/' + n, p => { cust.push([n, Date.now() - t0, p]) }])) })
const r = await s.init({ provideFormatter: true })
if (process.argv[3]) console.log(JSON.stringify(r.capabilities))
const f = `${P}/src/Tw.vue`, text = readFileSync(f, 'utf8'), c = `${P}/src/main.css`, ct = readFileSync(c, 'utf8')
const T = async (n, p) => { const t = Date.now(); try { const x = await p(); console.log(n, `[${Date.now() - t}ms]`, x) } catch (x) { console.log(n, 'ERR', x.message) } }
s.open(f, 'vue')
await T('class="text-br|', async () => labels(await s.at('completion', f, ...pos(text, 'text-br'), { context: { triggerKind: 1 } }), 6))
await T(':ui="{ base: items-c|', async () => labels(await s.at('completion', f, ...pos(text, "base: 'items-c"), { context: { triggerKind: 1 } }), 6))
await T('ui="items-c|', async () => labels(await s.at('completion', f, ...pos(text, 'ui="items-c'), { context: { triggerKind: 1 } }), 6))
await T('first item', async () => { const l = await s.at('completion', f, ...pos(text, 'text-br'), { context: { triggerKind: 1 } }); return JSON.stringify([l.isIncomplete, l.itemDefaults, items(l)[0]]).slice(0, 700) })
await T('resolve', async () => { const l = await s.at('completion', f, ...pos(text, 'text-br'), { context: { triggerKind: 1 } }); const i = { ...l.itemDefaults, ...items(l).find(x => /brand/.test(x.label)) }; if (l.itemDefaults?.data) i.data = { ...l.itemDefaults.data, ...i.data }; return JSON.stringify(await s.request('completionItem/resolve', i)).slice(0, 400) })
await T('hover', async () => JSON.stringify((await s.at('hover', f, ...pos(text, 'bg-bra')))?.contents))
await T('colors', async () => JSON.stringify(await s.request('textDocument/documentColor', { textDocument: { uri: uri(f) } })).slice(0, 200))
s.open(c, 'css')
await sleep(1200)
await T('css @apply', async () => labels(await s.at('completion', c, ...pos(ct, '@apply fl'), { context: { triggerKind: 1 } }), 5))
await T('css pull', async () => s.caps.diagnosticProvider ? dg((await s.pull(c)).items) : 'no provider')
console.log('push vue', dg(s.diags.get(uri(f))?.diagnostics), 'css', dg(s.diags.get(uri(c))?.diagnostics))
console.log('asked', [...new Set(asked)], 'custom', JSON.stringify(cust).slice(0, 500), 'reg', JSON.stringify(s.registered.map(r => [r.method, r.registerOptions])).slice(0, 1500))
console.log('log', JSON.stringify(s.log).slice(0, 500))
await s.stop(); killAll(); process.exit(0)
