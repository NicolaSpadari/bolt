// Minimal LSP stdio client for experiments.
import { spawn } from 'node:child_process'
import { readFileSync, appendFileSync, writeFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'

export const S = import.meta.dirname
export const NM = `${S}/srv/node_modules`
export const uri = p => pathToFileURL(p).href
export const sleep = ms => new Promise(r => setTimeout(r, ms))
const all = []
export const killAll = () => all.forEach(s => s.proc.kill('SIGKILL'))
process.on('exit', killAll)

export const caps = (over = {}) => ({
  general: { positionEncodings: ['utf-16'] },
  workspace: { configuration: true, workspaceFolders: true, applyEdit: true, didChangeConfiguration: { dynamicRegistration: true }, didChangeWatchedFiles: { dynamicRegistration: true }, diagnostics: { refreshSupport: true }, workspaceEdit: { documentChanges: true } },
  window: { workDoneProgress: true },
  textDocument: {
    synchronization: { dynamicRegistration: true, didSave: true },
    completion: { dynamicRegistration: true, contextSupport: true, completionList: { itemDefaults: ['commitCharacters', 'editRange', 'insertTextFormat', 'data'] }, completionItem: { snippetSupport: true, labelDetailsSupport: true, insertReplaceSupport: true, documentationFormat: ['markdown'], resolveSupport: { properties: ['documentation', 'detail', 'additionalTextEdits'] } } },
    hover: { contentFormat: ['markdown'] },
    codeAction: { dynamicRegistration: true, dataSupport: true, isPreferredSupport: true, resolveSupport: { properties: ['edit'] }, codeActionLiteralSupport: { codeActionKind: { valueSet: ['', 'quickfix', 'refactor', 'source', 'source.fixAll', 'source.organizeImports'] } } },
    formatting: { dynamicRegistration: true }, rangeFormatting: { dynamicRegistration: true }, onTypeFormatting: { dynamicRegistration: true },
    publishDiagnostics: { relatedInformation: true, versionSupport: true },
    diagnostic: { dynamicRegistration: true, relatedDocumentSupport: true },
    ...over,
  },
})

export class Server {
  constructor(name, args, { cwd = `${S}/proj`, config = () => null, handlers = {} } = {}) {
    Object.assign(this, { name, config, handlers, id: 0, pending: new Map(), diags: new Map(), log: [], registered: [], buf: Buffer.alloc(0) })
    this.trace = `${S}/trace-${name}.jsonl`
    writeFileSync(this.trace, '')
    this.proc = spawn(process.execPath, args, { cwd, stdio: ['pipe', 'pipe', 'pipe'] })
    this.proc.stdout.on('data', d => this.feed(d))
    this.proc.stderr.on('data', d => this.log.push(['stderr', String(d).slice(0, 300)]))
    this.proc.on('exit', c => { this.exited = c })
    all.push(this)
  }
  feed(d) {
    this.buf = Buffer.concat([this.buf, d])
    for (;;) {
      const h = this.buf.indexOf('\r\n\r\n')
      if (h < 0) return
      const len = +/content-length: (\d+)/i.exec(this.buf.toString('latin1', 0, h))[1]
      if (this.buf.length < h + 4 + len) return
      const m = JSON.parse(this.buf.toString('utf8', h + 4, h + 4 + len))
      this.buf = this.buf.subarray(h + 4 + len)
      this.recv(m)
    }
  }
  write(m) {
    m = { jsonrpc: '2.0', ...m }
    appendFileSync(this.trace, '> ' + JSON.stringify(m) + '\n')
    const b = JSON.stringify(m)
    this.proc.stdin.write(`Content-Length: ${Buffer.byteLength(b)}\r\n\r\n${b}`)
  }
  async recv(m) {
    appendFileSync(this.trace, '< ' + JSON.stringify(m) + '\n')
    if (m.method === undefined) {
      const p = this.pending.get(m.id); this.pending.delete(m.id)
      return m.error ? p?.reject(Object.assign(new Error(m.error.message), m.error)) : p?.resolve(m.result)
    }
    const h = this.handlers[m.method]
    if (m.id !== undefined) {
      let result = null
      if (h) result = await h(m.params)
      else if (m.method === 'workspace/configuration') result = m.params.items.map(i => this.config(i.section, i.scopeUri) ?? null)
      else if (m.method === 'client/registerCapability') this.registered.push(...m.params.registrations)
      else if (m.method === 'workspace/applyEdit') { (this.edits ??= []).push(m.params); result = { applied: true } }
      return this.write({ id: m.id, result })
    }
    if (h) return h(m.params)
    if (m.method === 'textDocument/publishDiagnostics') this.diags.set(m.params.uri, m.params)
    if (/logMessage|showMessage/.test(m.method)) this.log.push([m.method, m.params.message.slice(0, 300)])
  }
  request(method, params, timeout = 30000) {
    const id = ++this.id
    return new Promise((resolve, reject) => {
      const t = setTimeout(() => reject(new Error(`timeout ${this.name} ${method}`)), timeout)
      this.pending.set(id, { resolve: r => (clearTimeout(t), resolve(r)), reject: e => (clearTimeout(t), reject(e)) })
      this.write({ id, method, params })
    })
  }
  notify(method, params) { this.write({ method, params }) }
  async init(initializationOptions, root = `${S}/proj`, over) {
    const r = await this.request('initialize', { processId: process.pid, clientInfo: { name: 'probe' }, rootUri: uri(root), rootPath: root, capabilities: caps(over), initializationOptions, workspaceFolders: [{ uri: uri(root), name: 'root' }] })
    this.notify('initialized', {})
    this.caps = r.capabilities
    return r
  }
  open(path, languageId, text = readFileSync(path, 'utf8')) {
    this.notify('textDocument/didOpen', { textDocument: { uri: uri(path), languageId, version: 1, text } })
  }
  change(path, version, contentChanges) { this.notify('textDocument/didChange', { textDocument: { uri: uri(path), version }, contentChanges }) }
  at(method, path, line, character, extra = {}) { return this.request(`textDocument/${method}`, { textDocument: { uri: uri(path) }, position: { line, character }, ...extra }) }
  pull(path) { return this.request('textDocument/diagnostic', { textDocument: { uri: uri(path) } }) }
  async stop() { try { await this.request('shutdown', undefined, 3000); this.notify('exit') } catch {} await sleep(150); this.proc.kill('SIGKILL') }
}
export const items = r => (Array.isArray(r) ? r : r?.items) ?? []
export const labels = (r, n = 12) => { const l = items(r).map(i => i.label); return `${l.length}: ${l.slice(0, n).join(' | ')}` }
export const dg = l => (l ?? []).map(d => `${d.source}/${d.code?.value ?? d.code} L${d.range.start.line + 1}:${d.range.start.character} s${d.severity} ${d.message.split('\n')[0].slice(0, 90)}`)
export const pos = (text, needle, off = needle.length, from = 0) => { const i = text.indexOf(needle, from) + off; const l = text.slice(0, i).split('\n'); return [l.length - 1, l.at(-1).length] }
