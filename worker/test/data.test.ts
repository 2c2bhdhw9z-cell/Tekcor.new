import { describe, it, expect } from 'vitest'
import fs from 'node:fs'
import os from 'node:os'
import path from 'node:path'
import { execFileSync } from 'node:child_process'
import { DataRepo, ROLL_BYTES } from '../src/store/dataRepo.js'
import { Jobs, EpochChanged } from '../src/jobs.js'

function bareRemote() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'td-'))
  const bare = path.join(root, 'remote.git')
  execFileSync('git', ['init', '-q', '--bare', '-b', 'main', bare])
  const seed = path.join(root, 'seed')
  execFileSync('git', ['clone', '-q', bare, seed])
  fs.writeFileSync(path.join(seed, 'settings.json'), '{}\n')
  execFileSync('git', ['-c', 'user.name=t', '-c', 'user.email=t@t', 'add', '-A'], { cwd: seed })
  execFileSync('git', ['-c', 'user.name=t', '-c', 'user.email=t@t', 'commit', '-qm', 'seed'], { cwd: seed })
  execFileSync('git', ['push', '-q', 'origin', 'main'], { cwd: seed })
  return { root, bare: 'file://' + bare }
}

describe('tekcor-data (rule 43)', () => {
  it('appends, saves, and re-applies operations after someone else saved first', async () => {
    const { root, bare } = bareRemote()
    const a = await DataRepo.clone(bare, path.join(root, 'a'), { allowFileProtocol: true })
    const b = await DataRepo.clone(bare, path.join(root, 'b'), { allowFileProtocol: true })
    await a.apply({ kind: 'add_message', threadId: 't1', message: { text: 'from A sk-abcdefghijklmnopqrstuvwx' } })
    await b.apply({ kind: 'add_message', threadId: 't1', message: { text: 'from B' } })
    expect(await a.save('a', { force: true })).toBe(true)
    expect(await b.save('b', { force: true })).toBe(true) // rejected once, re-applied, pushed
    const c = await DataRepo.clone(bare, path.join(root, 'c'), { allowFileProtocol: true })
    const lines = await c.readLines('threads/t1')
    expect(lines.map((l) => l.text).sort()).toEqual(['from A [secret removed]', 'from B'])
  })

  it('rolls to a new file at 512 KB', async () => {
    const { root, bare } = bareRemote()
    const a = await DataRepo.clone(bare, path.join(root, 'a'), { allowFileProtocol: true })
    const chunk = 'x'.repeat(100_000)
    for (let i = 0; i < 7; i++) await a.apply({ kind: 'usage', month: '2026-11', entry: { chunk } })
    const files = fs.readdirSync(path.join(root, 'a', 'usage', '2026-11'))
    expect(files.sort()).toEqual(['1.jsonl', '2.jsonl'])
    expect(fs.statSync(path.join(root, 'a', 'usage', '2026-11', '1.jsonl')).size).toBeLessThanOrEqual(ROLL_BYTES)
  })

  it('throttles pushes while streaming (60 s)', async () => {
    const { root, bare } = bareRemote()
    let t = 1_000_000
    const a = new DataRepo((await DataRepo.clone(bare, path.join(root, 'a'), { allowFileProtocol: true })).dir, undefined, { allowFileProtocol: true, now: () => t })
    await a.apply({ kind: 'error_log', entry: { m: 1 } })
    expect(await a.save('x')).toBe(true)
    await a.apply({ kind: 'error_log', entry: { m: 2 } })
    expect(await a.save('x')).toBe(false)
    t += 61_000
    expect(await a.save('x')).toBe(true)
  })
})

describe('jobs, epochs and leases (rule 4, 41)', () => {
  it('saves steps, and a takeover stops the old computer writing', async () => {
    const { root, bare } = bareRemote()
    const dataA = await DataRepo.clone(bare, path.join(root, 'a'), { allowFileProtocol: true })
    const jobsA = new Jobs(dataA, 'sbx-A')
    jobsA.renewLease()
    let job = await jobsA.create({ projectSlug: 'p', threadId: 't', kind: 'build_all' })
    await dataA.save('create', { force: true })
    job = await jobsA.saveStep(job, { name: 'write files', status: 'done' })
    expect(job.steps.length).toBe(1)

    const dataB = await DataRepo.clone(bare, path.join(root, 'b'), { allowFileProtocol: true })
    const jobsB = new Jobs(dataB, 'sbx-B')
    const taken = await jobsB.takeOver(job.id)
    expect(taken.epoch).toBe(2)

    // A pulls the new state and must refuse to write.
    execFileSync('git', ['pull', '-q', '--rebase=false'], { cwd: path.join(root, 'a'), env: { ...process.env, GIT_AUTHOR_NAME: 't', GIT_AUTHOR_EMAIL: 't@t', GIT_COMMITTER_NAME: 't', GIT_COMMITTER_EMAIL: 't@t' } })
    await expect(jobsA.saveStep(job, { name: 'more', status: 'done' })).rejects.toBeInstanceOf(EpochChanged)
  })

  it('plans a pause before 55 minutes', () => {
    expect(Jobs.needsPlannedPause(0, 50 * 60_000)).toBe(false)
    expect(Jobs.needsPlannedPause(0, 54 * 60_000)).toBe(true)
  })
})
