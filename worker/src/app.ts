import fs from 'node:fs/promises'
import path from 'node:path'
import { randomUUID } from 'node:crypto'
import { git, githubRemote } from './git.js'
import { DataRepo } from './store/dataRepo.js'
import { quickBuild, history, restoreTo } from './runner.js'
import { Budget, monthKey, type Price } from './ai/spending.js'
import { aiSdkClient, ONEPROVIDER_ANTHROPIC, type Connection, classifyProviderError, PLAIN_PROBLEM } from './ai/providers.js'
import type { HMessage, ModelClient } from './ai/harness.js'
import { actionHash, checkApproval, type ApprovalRequest } from './auth.js'
import type { Handlers } from './server.js'

const SLUG = /^[a-z0-9][a-z0-9-]{0,60}$/
const OWNER = /^[A-Za-z0-9-]{1,39}$/
const REPO = /^[A-Za-z0-9._-]{1,100}$/

export interface AppDeps {
  root: string
  broadcast: (e: unknown) => void
  remote?: (owner: string, repo: string) => string
  makeModel?: (c: Connection, id: string, price: Price, context?: number) => ModelClient
  allowFileProtocol?: boolean
  now?: () => number
  fetchModels?: () => Promise<unknown>
}

interface RunningJob { id: string; slug: string; status: string; text?: string; commitSha?: string; costUsd?: number; error?: string; stop?: boolean }

/** The build computer's fixed set of endpoints (rule 2: no generic fetch the agent can steer). */
export function createApp(d: AppDeps): Handlers & { jobs: Map<string, RunningJob> } {
  const remote = d.remote ?? githubRemote
  const makeModel = d.makeModel ?? aiSdkClient
  const now = d.now ?? Date.now
  const jobs = new Map<string, RunningJob>()
  const busy = new Set<string>() // one build per project (rule 24)
  const approvals = new Map<string, ApprovalRequest & { resolve: (ok: boolean) => void }>()
  let data: DataRepo | null = null
  const opt = { allowFileProtocol: d.allowFileProtocol }
  const projectDir = (slug: string) => path.join(d.root, 'projects', slug)

  async function openProject(owner: string, repo: string, slug: string) {
    const dir = projectDir(slug)
    try {
      await fs.access(path.join(dir, '.git'))
      await git(dir, ['pull', '-q', '--ff-only'], opt).catch(() => undefined)
    } catch {
      await fs.mkdir(path.dirname(dir), { recursive: true })
      await git(path.dirname(dir), ['clone', '-q', remote(owner, repo), dir], opt)
    }
    return dir
  }

  async function spentThisMonth(tz: string): Promise<number> {
    if (!data) return 0
    const lines = await data.readLines(`usage/${monthKey(new Date(now()), tz)}`)
    return lines.reduce((a, l) => a + (Number(l.usd) || 0), 0)
  }

  return {
    jobs,
    async route(method, p, body) {
      if (method === 'POST' && p === '/data/open') {
        if (!OWNER.test(body?.owner ?? '')) return { status: 400, body: { error: 'bad owner' } }
        const dir = path.join(d.root, 'tekcor-data')
        try { await fs.access(path.join(dir, '.git')); data = new DataRepo(dir, undefined, opt) }
        catch { data = await DataRepo.clone(remote(body.owner, 'tekcor-data'), dir, opt) }
        return { status: 200, body: { ok: true } }
      }

      if (method === 'POST' && p === '/projects/open') {
        const { owner, repo, slug } = body ?? {}
        if (!OWNER.test(owner ?? '') || !REPO.test(repo ?? '') || !SLUG.test(slug ?? '')) return { status: 400, body: { error: 'bad project' } }
        await openProject(owner, repo, slug)
        return { status: 200, body: { ok: true } }
      }

      const hist = p.match(/^\/projects\/([a-z0-9-]+)\/history$/)
      if (method === 'GET' && hist) return { status: 200, body: { checkpoints: await history(projectDir(hist[1]), 50, opt) } }

      const rest = p.match(/^\/projects\/([a-z0-9-]+)\/restore$/)
      if (method === 'POST' && rest) {
        if (busy.has(rest[1])) return { status: 409, body: { error: 'A build is running in this project. Try again when it finishes.' } }
        const sha = await restoreTo(projectDir(rest[1]), String(body?.sha ?? ''), opt)
        await git(projectDir(rest[1]), ['push', '-q', 'origin', 'HEAD'], opt)
        return { status: 200, body: { sha } }
      }

      if (method === 'GET' && p === '/usage') {
        return { status: 200, body: { spentUsd: await spentThisMonth(body?.timeZone ?? 'America/New_York') } }
      }

      if (method === 'GET' && p === '/models' && d.fetchModels) return { status: 200, body: await d.fetchModels() }

      if (method === 'POST' && p === '/quick-build') {
        const b = body ?? {}
        if (!SLUG.test(b.slug ?? '') || typeof b.message !== 'string' || !b.message.trim()) return { status: 400, body: { error: 'bad request' } }
        if (typeof b.capUsd !== 'number' || b.capUsd <= 0) return { status: 400, body: { error: 'Set a monthly spending cap first.' } }
        if (busy.has(b.slug)) return { status: 409, body: { error: 'Another change is building in this project. It will start when that one finishes.' } }
        const id = randomUUID()
        const job: RunningJob = { id, slug: b.slug, status: 'running' }
        jobs.set(id, job)
        busy.add(b.slug)
        const conn: Connection = b.connection ?? ONEPROVIDER_ANTHROPIC
        const model = makeModel(conn, b.model?.id, b.model?.price ?? { input: 3, output: 15 }, b.model?.context)
        const cheap = b.cheap ? makeModel(conn, b.cheap.id, b.cheap.price ?? { input: 1, output: 5 }, b.cheap.context) : undefined
        const tz = b.timeZone ?? 'America/New_York'
        const spent = Math.max(Number(b.spentUsd) || 0, await spentThisMonth(tz))
        const budget = new Budget(spent, b.capUsd)
        const emit = (e: object) => d.broadcast({ jobId: id, slug: b.slug, ...e })
        ;(async () => {
          try {
            const dir = projectDir(b.slug)
            const rules = await fs.readFile(path.join(dir, '.tekcor', 'rules.md'), 'utf8').catch(() => '')
            const r = await quickBuild({
              projectDir: dir, message: b.message, history: (b.history ?? []) as HMessage[], rules, projectNotes: b.projectNotes ?? '',
              milestoneId: b.milestoneId, model, cheap, budget, askFirst: !!b.askFirst, allowFileProtocol: d.allowFileProtocol,
              approve: (call) => new Promise<boolean>((resolve) => {
                const requestId = randomUUID()
                const req = { requestId, expiresAt: now() + 30 * 60_000, actionHash: actionHash(call), deletesData: call.name === 'delete_file', resolve }
                approvals.set(requestId, req)
                emit({ type: 'needs_answer', requestId, actionHash: req.actionHash, expiresAt: req.expiresAt, action: call })
              }),
              runCommand: async () => 'Previews are not connected yet, so commands are skipped for now.',
              onEvent: (e) => { if (job.stop) throw new Error('stopped by owner'); emit({ type: 'progress', event: e }) },
              onLedger: async (e) => {
                if (data) await data.apply({ kind: 'usage', month: monthKey(new Date(now()), tz), entry: { at: new Date(now()).toISOString(), job: id, ...e } })
              },
            })
            if (r.commitSha) await git(dir, ['push', '-q', 'origin', 'HEAD'], opt)
            if (data) await data.save(`usage for job ${id}`, { force: true }).catch(() => undefined)
            Object.assign(job, { status: r.status === 'done' ? 'done' : r.status, text: r.text, commitSha: r.commitSha, costUsd: r.costUsd })
            emit({ type: 'done', status: job.status, text: r.text, commitSha: r.commitSha, costUsd: r.costUsd,
              message: r.status === 'paused_cap' ? 'Paused: monthly cap reached. Raise the cap to carry on.' : undefined })
          } catch (e: any) {
            const status = e?.statusCode ?? e?.status
            const problem = status ? classifyProviderError(status, e?.data ?? e?.responseBody, e?.responseHeaders) : 'other'
            Object.assign(job, { status: 'failed', error: PLAIN_PROBLEM[problem] })
            emit({ type: 'failed', message: job.stop ? 'Stopped.' : PLAIN_PROBLEM[problem] })
          } finally {
            busy.delete(b.slug)
          }
        })()
        return { status: 202, body: { jobId: id } }
      }

      const jobGet = p.match(/^\/jobs\/([0-9a-f-]+)$/)
      if (method === 'GET' && jobGet) {
        const j = jobs.get(jobGet[1])
        return j ? { status: 200, body: j } : { status: 404, body: { error: 'no such job' } }
      }

      const stop = p.match(/^\/jobs\/([0-9a-f-]+)\/stop$/)
      if (method === 'POST' && stop) {
        const j = jobs.get(stop[1])
        if (j) j.stop = true
        return { status: 200, body: { ok: !!j } }
      }

      const appr = p.match(/^\/approvals\/([0-9a-f-]+)$/)
      if (method === 'POST' && appr) {
        const req = approvals.get(appr[1])
        const check = checkApproval(req, { requestId: appr[1], actionHash: String(body?.actionHash ?? ''), fromLockScreen: !!body?.fromLockScreen }, now())
        if (!check.ok) return { status: 409, body: { error: check.reason } }
        approvals.delete(appr[1])
        req!.resolve(!!body?.approve)
        return { status: 200, body: { ok: true } }
      }

      return { status: 404, body: { error: 'no such endpoint' } }
    },
  }
}
