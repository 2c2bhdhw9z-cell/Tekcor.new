import { describe, it, expect } from 'vitest'
import { aiSdkClient, describeServiceFailure, isTransientError, ONEPROVIDER_ANTHROPIC } from '../src/ai/providers.js'
import { startApp, scripted, bareRepo, show, money } from './helpers.js'

const price = { input: 0.1, output: 0.5 }
const ask = { system: 's', messages: [{ role: 'user' as const, text: 'Clone my Continuum- repo.' }], tools: [], maxTokens: 32000 }
const down = () => new Response(JSON.stringify({ type: 'error', error: { type: 'server_error', message: 'Service temporarily unavailable; retry later' } }), { status: 503, headers: { 'content-type': 'application/json' } })
const ok = () => new Response([
  ['message_start', { type: 'message_start', message: { id: 'x', type: 'message', role: 'assistant', model: 'm', content: [], stop_reason: null, usage: { input_tokens: 1, output_tokens: 0 } } }],
  ['content_block_start', { type: 'content_block_start', index: 0, content_block: { type: 'text', text: '' } }],
  ['content_block_delta', { type: 'content_block_delta', index: 0, delta: { type: 'text_delta', text: 'ok' } }],
  ['content_block_stop', { type: 'content_block_stop', index: 0 }],
  ['message_delta', { type: 'message_delta', delta: { stop_reason: 'end_turn' }, usage: { output_tokens: 1 } }],
  ['message_stop', { type: 'message_stop' }],
].map(([n, e]) => `event: ${n}\ndata: ${JSON.stringify(e)}\n\n`).join(''), { status: 200, headers: { 'content-type': 'text/event-stream' } })

describe('OneProvider hiccups', () => {
  it('sends Claude Haiku 5.5 at Max exactly as Anthropic documents (model id, output_config.effort)', async () => {
    const bodies: any[] = []
    const fetch = (async (_u: any, init: any) => { bodies.push(JSON.parse(String(init.body))); return ok() }) as typeof globalThis.fetch
    await aiSdkClient(ONEPROVIDER_ANTHROPIC, 'claude-haiku-5-5', price, 1_000_000, 'max', fetch).step(ask as any)
    expect(bodies[0]).toMatchObject({ model: 'claude-haiku-5-5', output_config: { effort: 'max' }, stream: true, max_tokens: 32000 })
    expect(bodies[0].thinking).toBeUndefined()
  })

  it('tries a 503 again by itself, waiting 1s, 2s, 4s between tries', async () => {
    let n = 0; const waits: number[] = []
    const fetch = (async () => (++n < 3 ? down() : ok())) as typeof globalThis.fetch
    const r = await aiSdkClient(ONEPROVIDER_ANTHROPIC, 'claude-haiku-5-5', price, undefined, 'max', fetch, async (ms) => { waits.push(ms) }).step(ask as any)
    expect(r.text).toBe('ok')
    expect(n).toBe(3)
    expect(waits.map((w) => Math.round(w / 1000))).toEqual([1, 2])
  })

  it('gives up after five tries and says which model, what the service said and how many tries', async () => {
    let n = 0
    const fetch = (async () => { n++; return down() }) as typeof globalThis.fetch
    const err: any = await aiSdkClient(ONEPROVIDER_ANTHROPIC, 'claude-haiku-5-5', price, undefined, 'max', fetch, async () => {}).step(ask as any).catch((e) => e)
    expect(n).toBe(5)
    expect(err.statusCode).toBe(503)
    const said = describeServiceFailure(err, 'claude-haiku-5-5')!
    expect(said).toContain('claude-haiku-5-5')
    expect(said).toContain('after 5 tries')
    expect(said).toContain('error 503')
    expect(said).toContain('Service temporarily unavailable; retry later')
    expect(said).toMatch(/key and this chat are fine/)
  })

  it('does not retry a bad request, a refused key or an empty balance', async () => {
    for (const [status, body] of [[400, { type: 'error', error: { type: 'invalid_request_error', message: 'bad' } }], [401, { type: 'error', error: { type: 'authentication_error', message: 'Invalid API key' } }], [429, { type: 'error', error: { type: 'insufficient_balance', code: 'insufficient_quota', message: 'Top up' } }]] as const) {
      let n = 0
      const fetch = (async () => { n++; return new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } }) }) as typeof globalThis.fetch
      await aiSdkClient(ONEPROVIDER_ANTHROPIC, 'claude-haiku-5-5', price, undefined, undefined, fetch, async () => {}).step(ask as any).catch(() => undefined)
      expect(n).toBe(1)
    }
    expect(isTransientError({ statusCode: 429, responseHeaders: { 'x-should-retry': 'false' } })).toBe(false)
    expect(isTransientError({ statusCode: 429, data: { error: { type: 'rate_limit_error' } } })).toBe(true)
  })

  it('a job that hits a lasting 503 fails with the plain message, not "Service temporarily unavailable"', async () => {
    const err = Object.assign(new Error('Service temporarily unavailable; retry later'), { statusCode: 503, tekcorTries: 5 })
    const t = await startApp({ model: () => ({ id: 'claude-haiku-5-5', price, async step() { throw err } }) as any })
    const r = await t.call('POST', '/quick-build', { slug: 'demo', message: 'Clone my Continuum- repo.', model: { id: 'claude-haiku-5-5', effort: 'max' }, ...money })
    const done = await t.waitFor(r.body.jobId)
    expect(done.type).toBe('failed')
    expect(done.message).toMatch(/OneProvider couldn't run claude-haiku-5-5 after 5 tries: error 503/)
    expect(done.message).toMatch(/Try again in a minute, or pick another model/)
    t.close()
  })
})

describe('cloning "Continuum-"', () => {
  it('finds the repo from a name with a trailing dash and copies it', async () => {
    const t = await startApp({ repoListWaitMs: 50, listRepos: async () => ['me/tekcor-data', 'me/tekcor-p-demo', 'me/Continuum-', 'me/ContinuumSym', 'me/MAIPA-G'], model: () => scripted([
      () => ({ calls: [{ name: 'clone_repo', input: { repo: 'Continuum-' } }] }),
      () => ({ text: 'Copied.' }),
    ]) })
    bareRepo(t.root, 'me', 'Continuum-', { 'README.md': '# Continuum\n' })
    const r = await t.call('POST', '/quick-build', { slug: 'demo', message: 'Clone my Continuum- repo.', ...money })
    const done = await t.waitFor(r.body.jobId)
    expect(done.type).toBe('done')
    expect(show(t.projBare, 'HEAD:Continuum-/README.md')).toContain('# Continuum')
    t.close()
  })
})
