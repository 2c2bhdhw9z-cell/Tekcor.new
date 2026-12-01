import { describe, it, expect } from 'vitest'
import { startApp, scripted, money } from './helpers.js'

describe('needs you, seen from the background check-in', () => {
  it('a job waiting on an approval says so in GET /jobs/:id until it is answered', async () => {
    const t = await startApp({ model: () => scripted([() => ({ calls: [{ name: 'write_file', input: { path: 'a.txt', content: 'hi' } }] })]) })
    const q = await t.call('POST', '/quick-build', { slug: 'demo', threadId: 'demo', message: 'add a file', askFirst: true, ...money })
    let ask: any
    for (let k = 0; k < 200 && !ask; k++) { ask = t.events.find((e: any) => e.type === 'needs_answer'); if (!ask) await new Promise((r) => setTimeout(r, 10)) }
    expect(ask).toBeTruthy()
    const j = await t.call('GET', `/jobs/${q.body.jobId}`)
    expect(j.body.waiting).toMatchObject({ requestId: ask.requestId, actionHash: ask.actionHash, action: 'write file', deletesData: false })
    // Approve from the Lock Screen (after Face ID on the phone).
    const a = await t.call('POST', `/approvals/${ask.requestId}`, { approve: true, actionHash: ask.actionHash, fromLockScreen: true })
    expect(a.status).toBe(200)
    const done = await t.waitFor(q.body.jobId)
    expect(done.type).toBe('done')
    expect((await t.call('GET', `/jobs/${q.body.jobId}`)).body.waiting).toBeUndefined()
    t.close()
  })
})
