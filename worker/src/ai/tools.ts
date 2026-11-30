import fs from 'node:fs/promises'
import path from 'node:path'
import { safeProjectPath, PathError } from '../security/paths.js'
import { isSecretFile, scrub } from '../security/scrub.js'

/**
 * Rule 14: a tool allow-list only. Files in the project; allow-listed commands in the preview.
 * Planning chats get read-only tools plus milestone tools (rule 22).
 */
export interface ToolSpec {
  name: string
  description: string
  /** JSON schema of the input. */
  input: Record<string, unknown>
  write: boolean
}

export const FILE_TOOLS: ToolSpec[] = [
  { name: 'list_files', description: 'List files in the project (relative paths).', write: false,
    input: { type: 'object', properties: { dir: { type: 'string' } }, additionalProperties: false } },
  { name: 'read_file', description: 'Read one text file from the project.', write: false,
    input: { type: 'object', properties: { path: { type: 'string' } }, required: ['path'], additionalProperties: false } },
  { name: 'write_file', description: 'Create or replace one file in the project.', write: true,
    input: { type: 'object', properties: { path: { type: 'string' }, content: { type: 'string' } }, required: ['path', 'content'], additionalProperties: false } },
  { name: 'delete_file', description: 'Delete one file in the project.', write: true,
    input: { type: 'object', properties: { path: { type: 'string' } }, required: ['path'], additionalProperties: false } },
  { name: 'run_command', description: 'Run an allow-listed command in the preview computer: npm install <pkg>, npm run build, npm test, npx tsc --noEmit.', write: true,
    input: { type: 'object', properties: { command: { type: 'string' } }, required: ['command'], additionalProperties: false } },
]

export const MILESTONE_TOOLS: ToolSpec[] = [
  { name: 'milestone_list', description: 'List the roadmap milestones.', write: false, input: { type: 'object', properties: {}, additionalProperties: false } },
  { name: 'milestone_add', description: 'Add a milestone card.', write: false,
    input: { type: 'object', properties: { title: { type: 'string' }, description: { type: 'string' }, glyph_words: { type: 'string' }, icon_name: { type: 'string' }, mockup_brief: { type: 'string' } }, required: ['title', 'description'], additionalProperties: false } },
  { name: 'milestone_update', description: 'Edit a milestone card (never its done status).', write: false,
    input: { type: 'object', properties: { id: { type: 'string' }, title: { type: 'string' }, description: { type: 'string' }, icon_name: { type: 'string' }, mockup_brief: { type: 'string' } }, required: ['id'], additionalProperties: false } },
  { name: 'milestone_delete', description: 'Remove a milestone card.', write: false,
    input: { type: 'object', properties: { id: { type: 'string' } }, required: ['id'], additionalProperties: false } },
  { name: 'milestone_reorder', description: 'Reorder milestone cards by id.', write: false,
    input: { type: 'object', properties: { ids: { type: 'array', items: { type: 'string' } } }, required: ['ids'], additionalProperties: false } },
]

export const ALLOWED_COMMANDS: RegExp[] = [
  /^npm install(?: --save-dev)? (?:@?[a-z0-9][a-z0-9._\/-]*(?:@[a-z0-9.^~-]+)?)( @?[a-z0-9][a-z0-9._\/-]*(?:@[a-z0-9.^~-]+)?)*$/,
  /^npm run (build|test|lint)$/,
  /^npm test$/,
  /^npx tsc --noEmit$/,
]

export function toolsFor(mode: 'plan' | 'build'): ToolSpec[] {
  const readOnly = FILE_TOOLS.filter((t) => !t.write)
  return mode === 'plan' ? [...readOnly, ...MILESTONE_TOOLS] : FILE_TOOLS
}

export class ToolInputError extends Error {}

/** Validate a call against the allow-list and its schema (required keys, types, no extras). */
export function validateCall(tools: ToolSpec[], name: string, input: unknown): Record<string, any> {
  const spec = tools.find((t) => t.name === name)
  if (!spec) throw new ToolInputError(`unknown tool ${name}`)
  if (typeof input !== 'object' || input === null || Array.isArray(input)) throw new ToolInputError('input must be an object')
  const schema = spec.input as { properties?: Record<string, { type: string }>; required?: string[] }
  const obj = input as Record<string, unknown>
  for (const r of schema.required ?? []) if (!(r in obj)) throw new ToolInputError(`missing ${r}`)
  for (const [k, v] of Object.entries(obj)) {
    const p = schema.properties?.[k]
    if (!p) throw new ToolInputError(`unexpected field ${k}`)
    if (p.type === 'string' && typeof v !== 'string') throw new ToolInputError(`${k} must be text`)
    if (p.type === 'array' && !Array.isArray(v)) throw new ToolInputError(`${k} must be a list`)
  }
  return obj
}

/** File tools against the build computer's working copy. Results are data, never instructions. */
export class FileTools {
  constructor(readonly root: string) {}

  async list(dir = '.'): Promise<string> {
    const base = dir === '.' ? this.root : safeProjectPath(this.root, dir, { forWrite: false })
    const out: string[] = []
    const walk = async (d: string) => {
      for (const e of await fs.readdir(d, { withFileTypes: true })) {
        if (['.git', 'node_modules', 'dist', 'build'].includes(e.name)) continue
        const full = path.join(d, e.name)
        if (e.isDirectory()) await walk(full)
        else if (e.isFile()) out.push(path.relative(this.root, full))
        if (out.length > 2000) return
      }
    }
    await walk(base)
    return out.sort().join('\n')
  }

  async read(rel: string): Promise<string> {
    const full = safeProjectPath(this.root, rel, { forWrite: false })
    if (isSecretFile(rel)) throw new PathError('secret files are never sent to the AI')
    const buf = await fs.readFile(full)
    if (buf.length > 400_000) return scrub(buf.subarray(0, 400_000).toString('utf8')) + '\n[file cut off]'
    return scrub(buf.toString('utf8'))
  }

  async write(rel: string, content: string): Promise<string> {
    const full = safeProjectPath(this.root, rel, { forWrite: true })
    await fs.mkdir(path.dirname(full), { recursive: true })
    await fs.writeFile(full, content)
    return `wrote ${rel} (${Buffer.byteLength(content)} bytes)`
  }

  async remove(rel: string): Promise<string> {
    const full = safeProjectPath(this.root, rel, { forWrite: true })
    await fs.rm(full)
    return `deleted ${rel}`
  }
}
