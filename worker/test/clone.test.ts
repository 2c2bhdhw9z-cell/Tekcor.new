import { describe, it, expect } from 'vitest'
import { startApp, scripted, bareRepo, money, show } from './helpers.js'
import { explainGitFailure, cloneWithRetry } from '../src/git.js'
import os from 'node:os'

describe('getting repos from GitHub', () => {
  it('opening a missing project says why instead of a bare 500, with the real error as detail', async () => {
    const t = await startApp({ model: () => scripted([]) })
    const r = await t.call('POST', '/projects/open', { owner: 'me', repo: 'tekcor-p-nope', slug: 'nope' })
    expect(r.status).toBe(404)
    expect(r.body.error).toMatch(/GitHub didn't let tekcor open tekcor-p-nope/)
    expect(String(r.body.detail)).toMatch(/does not exist|not found|not appear to be a git repository/i)
    t.close()
  })

  it('explains DNS failures as GitHub being unreachable', () => {
    const e = explainGitFailure("fatal: unable to access 'https://github.com/me/tekcor-data.git/': Could not resolve host: github.com", 'x')
    expect(e.httpStatus).toBe(502)
    expect(e.friendly).toMatch(/couldn't reach GitHub/)
  })

  it('retries a transient clone failure, then gives up with a plain message', async () => {
    let err: any
    try { await cloneWithRetry(os.tmpdir(), ['-q', 'https://nonexistent.invalid/a/b.git', os.tmpdir() + '/never-' + Date.now()], 'b', { waitMs: [1, 1] }) } catch (e) { err = e }
    expect(err?.friendly).toBeTruthy()
  })

  it("the AI can copy one of the owner's repos into the project with clone_repo", async () => {
    const t = await startApp({ model: () => scripted([
      () => ({ calls: [{ name: 'clone_repo', input: { repo: 'vellum' } }] }),
      () => ({ text: 'Copied vellum in.' }),
    ]) })
    bareRepo(t.root, 'me', 'vellum', { 'README.md': '# Vellum\n', '.github/workflows/ci.yml': 'on: push\n' })
    const r = await t.call('POST', '/quick-build', { slug: 'demo', message: 'Clone my vellum repo', ...money })
    const done = await t.waitFor(r.body.jobId)
    expect(done.type).toBe('done')
    const tool = t.events.find((e) => e.type === 'progress' && e.event?.type === 'tool' && e.event.name === 'clone_repo')
    expect(tool.event.ok).toBe(true)
    expect(show(t.projBare, 'HEAD:vellum/README.md')).toContain('# Vellum')
    expect(() => show(t.projBare, 'HEAD:vellum/.github/workflows/ci.yml')).toThrow()
    t.close()
  })
})

describe('photos in a message', () => {
  it('passes attached photos to the model and saves them in the project', async () => {
    const seen: any[] = []
    const model = scripted([(input) => { seen.push(input.messages); return { text: 'Nice logo.' } }])
    const t = await startApp({ model: () => model })
    const png = Buffer.from('89504e470d0a1a0a', 'hex').toString('base64')
    const r = await t.call('POST', '/quick-build', { slug: 'demo', message: 'Use this logo', images: [{ mime: 'image/png', b64: png }], ...money })
    const done = await t.waitFor(r.body.jobId)
    expect(done.type).toBe('done')
    const last = seen[0].find((m: any) => m.role === 'user')
    expect(last.images?.length ?? last.content?.length).toBeTruthy()
    expect(JSON.stringify(last)).toContain('.tekcor/attachments/')
    const bad = await t.call('POST', '/quick-build', { slug: 'demo', message: 'x', images: [{ mime: 'text/html', b64: 'aGk=' }], ...money })
    expect(bad.status).toBe(400)
    t.close()
  })
})
