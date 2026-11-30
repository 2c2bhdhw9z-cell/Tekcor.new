import { randomUUID } from 'node:crypto'
import { isoNow } from './roadmap.js'
import { asData } from '../ai/harness.js'
import type { ToolSpec } from '../ai/tools.js'

/**
 * The Canvas (rules 30-35): one per project. Layout, notes and summaries live in tekcor-data
 * (projects/<slug>/canvas.json); files are release assets on the project repo's "canvas" release.
 */
export type Kind = 'file' | 'picture' | 'pdf' | 'ipa' | 'apk' | 'zip' | 'video' | 'link' | 'note' | 'project_notes'
export interface CanvasItem {
  id: string; kind: Kind; title: string
  x: number; y: number; w: number; h: number
  group: string | null; remember: boolean; summary: string | null
  added_by: 'owner' | 'agent'; size: number | null; asset_ref: string | null
  text: string | null; url: string | null; versions: string[]
  updated_at: string
}
export interface Canvas { items: CanvasItem[] }

export type CanvasOp =
  | { op: 'add'; item: CanvasItem }
  | { op: 'update'; id: string; fields: Partial<Pick<CanvasItem, 'title' | 'text' | 'summary' | 'x' | 'y' | 'group' | 'remember' | 'url'>> }
  | { op: 'remove'; id: string }

export function applyCanvasOps(c: Canvas, ops: CanvasOp[], now = Date.now()): Canvas {
  const items = c.items.map((i) => ({ ...i }))
  for (const o of ops) {
    if (o.op === 'add') { if (!items.some((i) => i.id === o.item.id)) items.push(o.item) }
    else if (o.op === 'remove') { const k = items.findIndex((i) => i.id === o.id); if (k >= 0) items.splice(k, 1) }
    else {
      const it = items.find((i) => i.id === o.id)
      if (it) { Object.assign(it, Object.fromEntries(Object.entries(o.fields).filter(([, v]) => v !== undefined))); it.updated_at = isoNow(now) }
    }
  }
  return { items }
}

export function newItem(p: Partial<CanvasItem> & { kind: Kind; title: string; added_by: 'owner' | 'agent' }, existing: CanvasItem[] = [], now = Date.now()): CanvasItem {
  // First free spot in a 4-wide grid, so a removed card never makes the next one land on another.
  let n = 0
  const spot = (k: number) => ({ x: 40 + (k % 4) * 260, y: 40 + Math.floor(k / 4) * 220 })
  while (existing.some((i) => Math.abs(i.x - spot(n).x) < 130 && Math.abs(i.y - spot(n).y) < 110)) n++
  return {
    id: randomUUID(), ...spot(n), w: 240, h: 180,
    group: null, remember: false, summary: null, size: null, asset_ref: null, text: null, url: null, versions: [],
    updated_at: isoNow(now), ...p,
  }
}

export const CANVAS_TOOLS: ToolSpec[] = [
  { name: 'canvas_list', description: 'List the items on this project\'s Canvas with their summaries.', write: false, input: { type: 'object', properties: {}, additionalProperties: false } },
  { name: 'canvas_open', description: 'Open one Canvas item and read its content.', write: false,
    input: { type: 'object', properties: { id: { type: 'string' } }, required: ['id'], additionalProperties: false } },
  { name: 'canvas_add', description: 'Add a note or a link to the Canvas.', write: false,
    input: { type: 'object', properties: { kind: { type: 'string' }, title: { type: 'string' }, text: { type: 'string' }, url: { type: 'string' } }, required: ['kind', 'title'], additionalProperties: false } },
  { name: 'canvas_update', description: 'Update a Canvas item\'s text (your own notes and project notes), summary, position or group.', write: false,
    input: { type: 'object', properties: { id: { type: 'string' }, text: { type: 'string' }, summary: { type: 'string' }, group: { type: 'string' } }, required: ['id'], additionalProperties: false } },
  { name: 'canvas_remove', description: 'Remove a Canvas item. Removing something the owner added needs their approval.', write: false,
    input: { type: 'object', properties: { id: { type: 'string' } }, required: ['id'], additionalProperties: false } },
]

const TEXTY = /\.(txt|md|markdown|json|csv|tsv|html?|css|js|ts|tsx|jsx|xml|ya?ml|svg|log)$/i

/** Rule 33: canvas content is data, except notes the owner wrote. */
export function itemContent(i: CanvasItem, fileText?: string): string {
  if ((i.kind === 'note' || i.kind === 'project_notes') && i.added_by === 'owner') return `Owner's note "${i.title}":\n${i.text ?? ''}`
  if (i.kind === 'note' || i.kind === 'project_notes') return asData(`canvas:${i.title} (drafted by the assistant)`, i.text ?? '')
  if (i.kind === 'link') return asData(`canvas-link:${i.title}`, `${i.url ?? ''}\n${i.summary ?? ''}`)
  if (fileText !== undefined) return asData(`canvas-file:${i.title}`, fileText)
  return asData(`canvas-file:${i.title}`, `${i.summary ?? 'No summary yet.'}\n(Full reading of ${i.kind} files happens in the inspector computer, which isn't connected yet.)`)
}

export const isTexty = (title: string) => TEXTY.test(title)

/** Rule 32: canvas index, project notes and Remember items go into every prompt. */
export function canvasPrompt(c: Canvas): string[] {
  if (!c.items.length) return []
  const index = c.items.map((i) => `- [${i.id.slice(0, 8)}] ${i.kind}: ${i.title}${i.summary ? ` — ${i.summary.slice(0, 160)}` : ''}`).join('\n')
  const parts = [asData('canvas-index', index)]
  const notes = c.items.find((i) => i.kind === 'project_notes')
  if (notes?.text) parts.push(itemContent(notes))
  for (const i of c.items.filter((x) => x.remember && x.kind !== 'project_notes')) parts.push(itemContent(i))
  return parts
}

export class CanvasToolbox {
  ops: CanvasOp[] = []
  constructor(private base: Canvas, private readFile: (i: CanvasItem) => Promise<string | undefined> = async () => undefined) {}
  get current() { return applyCanvasOps(this.base, this.ops) }
  private find(id: string) {
    const c = this.current.items
    return c.find((i) => i.id === id) ?? c.find((i) => i.id.startsWith(id) && id.length >= 6)
  }

  /** Owner-added items need approval before removal (rule 31). */
  needsApproval(name: string, input: Record<string, any>): boolean {
    return name === 'canvas_remove' && this.find(String(input.id))?.added_by === 'owner'
  }

  async run(name: string, input: Record<string, any>): Promise<string> {
    switch (name) {
      case 'canvas_list': return JSON.stringify(this.current.items.map((i) => ({ id: i.id, kind: i.kind, title: i.title, summary: i.summary, remember: i.remember, added_by: i.added_by })))
      case 'canvas_open': {
        const it = this.find(String(input.id))
        if (!it) throw new Error('no canvas item with that id')
        return itemContent(it, isTexty(it.title) && it.asset_ref ? await this.readFile(it) : undefined)
      }
      case 'canvas_add': {
        const kind = input.kind === 'link' ? 'link' : 'note'
        if (kind === 'link' && !/^https:\/\//.test(String(input.url ?? ''))) throw new Error('links must start with https://')
        const item = newItem({ kind, title: String(input.title).slice(0, 120), text: input.text ?? null, url: input.url ?? null, added_by: 'agent' }, this.current.items)
        this.ops.push({ op: 'add', item })
        return `added ${item.id}`
      }
      case 'canvas_update': {
        let it = this.find(String(input.id))
        if (!it && input.id === 'project_notes') {
          const item = newItem({ kind: 'project_notes', title: 'Project notes', added_by: 'agent', text: '' }, this.current.items)
          this.ops.push({ op: 'add', item }); it = item
        }
        if (!it) throw new Error('no canvas item with that id')
        if (input.text !== undefined && it.added_by === 'owner' && it.kind !== 'project_notes') throw new Error('only the owner edits their own notes')
        this.ops.push({ op: 'update', id: it.id, fields: { text: input.text, summary: input.summary, group: input.group } })
        return `updated ${it.id}`
      }
      case 'canvas_remove': {
        const it = this.find(String(input.id))
        if (!it) throw new Error('no canvas item with that id')
        this.ops.push({ op: 'remove', id: it.id })
        return `removed ${it.id}`
      }
      default: throw new Error(`no such tool ${name}`)
    }
  }
}
