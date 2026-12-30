import { Server, S, NM, uri, sleep, dg, killAll } from './lsp.mjs'
const plug = { typescript: {}, vtsls: { autoUseWorkspaceTsdk: true, tsserver: { globalPlugins: [{ name: '@vue/typescript-plugin', location: `${S}/srv`, languages: ['vue'], configNamespace: 'typescript', enableForWorkspaceTypeScriptVersions: true }] } } }
const v = new Server('vtsls', [`${NM}/@vtsls/language-server/bin/vtsls.js`, '--stdio'], { config: () => plug })
await v.init(); await sleep(800)
const f = `${S}/proj/src/Clean.vue`; v.open(f, 'vue'); await sleep(2000)
console.log('hover1', JSON.stringify((await v.at('hover', f, 2, 4))?.contents))
v.notify('workspace/didChangeConfiguration', { settings: { typescript: {} } }); await sleep(3000)
try { console.log('hover after partial push', JSON.stringify((await v.at('hover', f, 2, 4))?.contents)) } catch (e) { console.log('ERR', e.message) }
console.log(v.log.map(l => l[1]).filter(l => /sserver from/.test(l)))
await v.stop(); killAll(); process.exit(0)
