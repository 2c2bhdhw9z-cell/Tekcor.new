import { describe, it, expect } from 'vitest'
import fs from 'node:fs/promises'
import os from 'node:os'
import path from 'node:path'
import { CanvasToolbox, newItem, kindFor, tidy } from '../src/features/canvas.js'
import { describeFile, pictureSize } from '../src/features/canvasFiles.js'

function png(w: number, h: number) {
  const b = Buffer.alloc(33); b.writeUInt32BE(0x89504e47, 0); b.writeUInt32BE(0x0d0a1a0a, 4); b.writeUInt32BE(13, 8); b.write('IHDR', 12, 'latin1'); b.writeUInt32BE(w, 16); b.writeUInt32BE(h, 20); return b
}

describe('canvas tools: full control', () => {
  it('adds files from the project or from text, versions same-name files, copies back, renames, moves, tidies', async () => {
    const dir = await fs.mkdtemp(path.join(os.tmpdir(), 'cv-'))
    await fs.mkdir(path.join(dir, 'docs'))
    await fs.writeFile(path.join(dir, 'docs', 'spec.md'), '# Spec')
    const store = new Map<string, Buffer>()
    let n = 0
    const box = new CanvasToolbox({ items: [] }, {
      projectDir: dir,
      upload: async (_name, bytes) => { const ref = String(++n); store.set(ref, bytes); return { assetRef: ref, size: bytes.length } },
      read: async (ref) => store.get(ref),
      describe: describeFile,
    })
    expect(await box.run('canvas_add', { kind: 'file', title: 'spec.md', path: 'docs/spec.md' })).toMatch(/^added /)
    expect(await box.run('canvas_add', { kind: 'file', title: 'spec.md', text: '# Spec v2' })).toMatch(/^new version of /)
    const spec = box.current.items[0]
    expect(spec.versions).toEqual(['1'])
    expect(spec.kind).toBe('file')
    expect(await box.run('canvas_open', { id: spec.id })).toContain('# Spec v2')
    expect(await box.run('canvas_open', { id: spec.id, version: 0 })).toContain('# Spec')
    await box.run('canvas_copy_to_project', { id: spec.id, path: 'public/spec.md', version: 0 })
    expect(await fs.readFile(path.join(dir, 'public', 'spec.md'), 'utf8')).toBe('# Spec')
    await expect(box.run('canvas_copy_to_project', { id: spec.id, path: '../outside.md' })).rejects.toThrow(/outside/)
    await expect(box.run('canvas_add', { kind: 'file', title: 'x', path: '.git/config' })).rejects.toThrow(/outside/)

    await box.run('canvas_add', { kind: 'note', title: 'Idea', text: 'Dark mode', group: 'ideas' })
    const note = box.current.items[1]
    await box.run('canvas_update', { id: note.id, title: 'Big idea', x: 900, y: 500, remember: true })
    const moved = box.current.items[1]
    expect([moved.title, moved.x, moved.y, moved.remember]).toEqual(['Big idea', 900, 500, true])
    await box.run('canvas_tidy', {})
    const spots = box.current.items.map((i) => [i.x, i.y])
    expect(new Set(spots.map(String)).size).toBe(spots.length)
    const list = JSON.parse(await box.run('canvas_list', {}))
    expect(list[0].versions).toBe(2)
  })

  it('reads pictures and archives without running them', async () => {
    expect(pictureSize(png(640, 480))).toEqual({ w: 640, h: 480 })
    expect(await describeFile('logo.png', png(64, 32))).toContain('64×32 px')
    expect(kindFor('App.ipa')).toBe('ipa')
    expect(kindFor('photo.HEIC')).toBe('picture')
    expect(kindFor('notes.bin')).toBe('file')
  })

  it('tidy puts every card on its own grid spot, grouped', () => {
    const items = ['b', 'a', 'c'].map((t, k) => ({ ...newItem({ kind: 'note', title: t, added_by: 'agent' }), group: k === 1 ? 'g' : null, x: 40, y: 40 }))
    const s = tidy(items)
    expect(s[0].id).toBe(items[1].id)
    expect(new Set(s.map((p) => `${p.x},${p.y}`)).size).toBe(3)
  })

  it('without the phone, adding a file says why', async () => {
    const box = new CanvasToolbox({ items: [] }, {})
    await expect(box.run('canvas_add', { kind: 'file', title: 'a.txt', text: 'hi' })).rejects.toThrow(/phone/)
  })
})
