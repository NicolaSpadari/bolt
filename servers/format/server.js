// Formats with the Prettier of the project, or with a command of its settings, for those who speak the language server protocol.
// The options of a request may carry `command` with `arguments`, and `loud` to be told why nothing was formatted.
const { spawn } = require('node:child_process')
const { existsSync } = require('node:fs')
const { createRequire } = require('node:module')
const { dirname, join } = require('node:path')
const { fileURLToPath } = require('node:url')

const texts = new Map()
const PARSERS = { javascript: 'babel', javascriptreact: 'babel', typescript: 'typescript', typescriptreact: 'typescript', jsonc: 'json' }

function send(message) {
	const body = JSON.stringify({ jsonrpc: '2.0', ...message })
	process.stdout.write(`Content-Length: ${Buffer.byteLength(body)}\r\n\r\n${body}`)
}

function offset(text, { line, character }) {
	let at = 0
	for (let n = 0; n < line; n++) {
		const next = text.indexOf('\n', at)
		if (next < 0) return text.length
		at = next + 1
	}
	return Math.min(at + character, text.length)
}

function place(text, at) {
	const before = text.slice(0, at)
	return { line: before.split('\n').length - 1, character: at - (before.lastIndexOf('\n') + 1) }
}

// The nearest folder with a package.json and a Prettier of its own.
function nearest(file, wanted) {
	for (let dir = dirname(file); ; dir = dirname(dir)) {
		if (existsSync(join(dir, 'package.json')) && existsSync(join(dir, wanted))) return dir
		if (dir === dirname(dir)) return undefined
	}
}

async function pretty(file, { text, language }, range) {
	const dir = nearest(file, 'node_modules/prettier/package.json')
	if (!dir) throw new Error('Prettier is not among the packages of the project')
	const prettier = createRequire(join(dir, 'package.json'))('prettier')
	const config = await prettier.resolveConfig(file, { editorconfig: true, useCache: false }) ?? {}
	const ignores = nearest(file, '.prettierignore')
	const { ignored, inferredParser } = await prettier.getFileInfo(file, { ignorePath: ignores && join(ignores, '.prettierignore'), plugins: config.plugins })
	if (ignored) return text
	const options = { ...config, filepath: file }
	if (!options.parser && !inferredParser) options.parser = PARSERS[language] ?? language
	if (range) Object.assign(options, { rangeStart: offset(text, range.start), rangeEnd: offset(text, range.end) })
	return prettier.format(text, options)
}

function run(file, text, command, args) {
	return new Promise((resolve, reject) => {
		const child = spawn(command, args.map(arg => arg.replaceAll('{buffer_path}', file)))
		const out = []
		const wrong = []
		child.stdout.on('data', data => out.push(data))
		child.stderr.on('data', data => wrong.push(data))
		child.on('error', reject)
		child.stdin.on('error', () => {})
		child.on('close', (code) => {
			// Some rewrite the file and say nothing: that is no empty text.
			if (code === 0) resolve(Buffer.concat(out).toString() || text)
			else reject(new Error(Buffer.concat(wrong).toString() || `it ended with ${code}`))
		})
		child.stdin.end(text)
	})
}

async function format({ textDocument: { uri }, options, range }) {
	const file = fileURLToPath(uri)
	const doc = texts.get(uri)
	const old = doc.text
	try {
		const made = options.command ? await run(file, old, options.command, options.arguments ?? []) : await pretty(file, doc, range)
		const text = made.replaceAll('\r\n', '\n')
		if (text === old) return []
		// What is the same at both ends is left out, by whole lines.
		let from = 0
		while (from < old.length && old[from] === text[from]) from++
		from = old.slice(0, from).lastIndexOf('\n') + 1
		let same = 0
		const most = Math.min(old.length, text.length) - from
		while (same < most && old[old.length - 1 - same] === text[text.length - 1 - same]) same++
		const line = old.indexOf('\n', old.length - same)
		same = line < 0 ? 0 : old.length - line
		return [{ range: { start: place(old, from), end: place(old, old.length - same) }, newText: text.slice(from, text.length - same) }]
	}
	catch (error) {
		if (options.loud) send({ method: 'window/showMessage', params: { type: 2, message: `${options.command ? `${options.command}: ` : ''}${String(error.message).split('\n')[0]}` } })
		return []
	}
}

const answers = {
	'initialize': () => ({ capabilities: { textDocumentSync: 2, documentFormattingProvider: true, documentRangeFormattingProvider: true } }),
	'shutdown': () => null,
	'textDocument/formatting': format,
	'textDocument/rangeFormatting': format,
	'textDocument/didOpen': ({ textDocument: { uri, text, languageId } }) => { texts.set(uri, { text, language: languageId }) },
	'textDocument/didClose': ({ textDocument: { uri } }) => { texts.delete(uri) },
	'textDocument/didChange': ({ textDocument: { uri }, contentChanges }) => {
		const doc = texts.get(uri)
		for (const { range, text } of contentChanges) doc.text = range ? doc.text.slice(0, offset(doc.text, range.start)) + text + doc.text.slice(offset(doc.text, range.end)) : text
	},
}

async function take({ id, method, params }) {
	if (!answers[method]) {
		if (id !== undefined && method) send({ id, error: { code: -32601, message: method } })
		return
	}
	const result = await answers[method](params)
	if (id !== undefined) send({ id, result })
}

let waiting = Buffer.alloc(0)
process.stdin.on('data', (data) => {
	waiting = Buffer.concat([waiting, data])
	for (;;) {
		const end = waiting.indexOf('\r\n\r\n')
		if (end < 0) return
		const size = Number(/Content-Length: (\d+)/i.exec(waiting.toString('latin1', 0, end))[1])
		if (waiting.length < end + 4 + size) return
		const body = waiting.toString('utf8', end + 4, end + 4 + size)
		waiting = waiting.subarray(end + 4 + size)
		take(JSON.parse(body))
	}
})
process.stdin.on('end', () => process.exit(0))
