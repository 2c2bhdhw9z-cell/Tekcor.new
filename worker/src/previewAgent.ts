import fs from 'node:fs'
import fsp from 'node:fs/promises'
import path from 'node:path'
import { execFile } from 'node:child_process'
import { createServer, type SecretStore } from './server.js'
import { safeProjectPath } from './security/paths.js'
import { ALLOWED_COMMANDS } from './ai/tools.js'

/**
 * Runs inside each preview computer (rule 3) next to the Vite dev server. It only accepts file
 * syncs and allow-listed commands from the build computer that claimed it. No keys live here.
 */
export const SKIP = /^(node_modules|\.git|dist|build)(\/|$)/

export function createPreviewAgent(appDir: string, secrets: SecretStore) {
  return createServer(secrets, {
    async route(method, p, body) {
      if (method === 'POST' && p === '/sync') {
        const files = Array.isArray(body?.files) ? body.files : []
        const deletes: string[] = Array.isArray(body?.deletes) ? body.deletes : []
        if (body?.full) {
          const keep = new Set(files.map((f: any) => String(f.path)))
          for (const rel of await listFiles(appDir)) if (!keep.has(rel)) await fsp.rm(path.join(appDir, rel), { force: true })
        }
        for (const f of files) {
          const rel = String(f.path)
          if (SKIP.test(rel)) continue
          const full = safeProjectPath(appDir, rel, { forWrite: false })
          await fsp.mkdir(path.dirname(full), { recursive: true })
          await fsp.writeFile(full, Buffer.from(String(f.b64 ?? ''), 'base64'))
        }
        for (const rel of deletes) if (!SKIP.test(rel)) await fsp.rm(safeProjectPath(appDir, rel, { forWrite: false }), { force: true })
        return { status: 200, body: { ok: true, written: files.length, deleted: deletes.length } }
      }
      if (method === 'POST' && p === '/run') {
        const cmd = String(body?.command ?? '').trim()
        if (!ALLOWED_COMMANDS.some((re) => re.test(cmd))) return { status: 400, body: { error: 'that command is not on the allow-list' } }
        const [bin, ...args] = cmd.split(/\s+/)
        const r = await new Promise<{ code: number; output: string }>((resolve) => {
          execFile(bin, args, { cwd: appDir, timeout: 5 * 60_000, maxBuffer: 8 * 1024 * 1024, env: { ...process.env, CI: '1' } }, (err, stdout, stderr) => {
            resolve({ code: err ? (typeof (err as any).code === 'number' ? (err as any).code : 1) : 0, output: (stdout + stderr).slice(-20_000) })
          })
        })
        return { status: 200, body: r }
      }
      return { status: 404, body: { error: 'no such endpoint' } }
    },
  })
}

export async function listFiles(root: string): Promise<string[]> {
  const out: string[] = []
  const walk = async (d: string) => {
    for (const e of await fsp.readdir(d, { withFileTypes: true })) {
      const full = path.join(d, e.name)
      const rel = path.relative(root, full)
      if (SKIP.test(rel)) continue
      if (e.isDirectory()) await walk(full)
      else if (e.isFile()) out.push(rel)
    }
  }
  await walk(root)
  return out
}

// Entry point inside the preview template.
if (process.argv[1] && process.argv[1].endsWith('previewAgent.js')) {
  const appDir = process.env.TEKCOR_APP_DIR ?? '/home/user/app'
  const secretFile = '/home/user/.tekcor-preview-secret'
  let secret: string | null = null
  try { secret = fs.readFileSync(secretFile, 'utf8').trim() || null } catch { /* unclaimed */ }
  const srv = createPreviewAgent(appDir, {
    get: () => secret,
    claim: (s) => { fs.writeFileSync(secretFile, s, { mode: 0o600 }); secret = s },
  })
  srv.server.listen(Number(process.env.AGENT_PORT ?? 8081), () => console.log('tekcor preview agent on 8081'))
}
