import { execFile } from 'node:child_process'
import fs from 'node:fs/promises'
import os from 'node:os'
import path from 'node:path'

const run = (cmd: string, args: string[], ms = 20_000) => new Promise<string>((resolve) => {
  execFile(cmd, args, { timeout: ms, maxBuffer: 4_000_000 }, (err, stdout) => resolve(err && !stdout ? '' : String(stdout)))
})

/** Picture size from the file header (PNG, GIF, JPEG); undefined for anything else. */
export function pictureSize(b: Buffer): { w: number; h: number } | undefined {
  if (b.length > 24 && b.readUInt32BE(0) === 0x89504e47) return { w: b.readUInt32BE(16), h: b.readUInt32BE(20) }
  if (b.length > 10 && b.subarray(0, 3).toString('latin1') === 'GIF') return { w: b.readUInt16LE(6), h: b.readUInt16LE(8) }
  if (b.length > 4 && b[0] === 0xff && b[1] === 0xd8) {
    let i = 2
    while (i + 9 < b.length) {
      if (b[i] !== 0xff) { i++; continue }
      const m = b[i + 1], len = b.readUInt16BE(i + 2)
      if (m >= 0xc0 && m <= 0xcf && m !== 0xc4 && m !== 0xc8 && m !== 0xcc) return { w: b.readUInt16BE(i + 7), h: b.readUInt16BE(i + 5) }
      i += 2 + len
    }
  }
  return undefined
}

/**
 * What the model can read from a Canvas file that isn't plain text: a PDF's text, an archive's
 * file list (ipa/apk/zip), a picture's size. The file is only read, never run.
 */
export async function describeFile(title: string, b: Buffer): Promise<string> {
  const lower = title.toLowerCase()
  const kb = `${Math.max(1, Math.round(b.length / 1024))} KB`
  const dir = await fs.mkdtemp(path.join(os.tmpdir(), 'canvas-'))
  const file = path.join(dir, 'f' + (path.extname(lower).replace(/[^.a-z0-9]/g, '') || '.bin'))
  try {
    await fs.writeFile(file, b)
    if (lower.endsWith('.pdf')) {
      const text = (await run('pdftotext', ['-layout', '-l', '60', file, '-'])).trim()
      return text ? `PDF, ${kb}. Its text (first 60 pages):\n${text.slice(0, 200_000)}` : `PDF, ${kb}. It has no text layer (scanned pages or pictures only), or the PDF reader isn't on this build computer.`
    }
    if (/\.(zip|ipa|apk|aab|jar)$/.test(lower)) {
      const list = (await run('unzip', ['-l', file])).trim()
      const lines = list.split('\n')
      return list ? `Archive, ${kb}, ${Math.max(0, lines.length - 5)} entries:\n${lines.slice(0, 2000).join('\n')}` : `Archive, ${kb}. It couldn't be opened as a zip.`
    }
    const size = pictureSize(b)
    if (size) return `Picture, ${size.w}×${size.h} px, ${kb}. To use it in the app, copy it into the project with canvas_copy_to_project.`
    if (/\.(png|jpe?g|gif|webp|heic|heif|bmp|tiff?)$/.test(lower)) return `Picture, ${kb}. To use it in the app, copy it into the project with canvas_copy_to_project.`
    const head = b.subarray(0, 4000)
    const printable = head.filter((c) => c === 9 || c === 10 || c === 13 || (c >= 32 && c < 127)).length
    if (head.length && printable / head.length > 0.95) return b.subarray(0, 2_000_000).toString('utf8')
    return `${path.extname(lower).slice(1).toUpperCase() || 'Binary'} file, ${kb}. It isn't text; copy it into the project with canvas_copy_to_project to use it.`
  } finally {
    await fs.rm(dir, { recursive: true, force: true }).catch(() => undefined)
  }
}
