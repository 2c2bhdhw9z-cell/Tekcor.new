import { describe, it, expect } from 'vitest'
import { aiSdkClient, effortFor, ONEPROVIDER_ANTHROPIC, ONEPROVIDER_OPENAI } from '../src/ai/providers.js'

/** Captures the JSON body the SDK would send to OneProvider and answers like it. */
function capture(protocol: 'openai' | 'anthropic') {
  const bodies: any[] = []
  const fetch = (async (_url: any, init: any) => {
    bodies.push(JSON.parse(String(init.body)))
    const json = protocol === 'openai'
      ? { id: 'x', object: 'chat.completion', created: 0, model: 'm', choices: [{ index: 0, message: { role: 'assistant', content: 'ok' }, finish_reason: 'stop' }], usage: { prompt_tokens: 1, completion_tokens: 1, total_tokens: 2 } }
      : { id: 'x', type: 'message', role: 'assistant', model: 'm', content: [{ type: 'text', text: 'ok' }], stop_reason: 'end_turn', usage: { input_tokens: 1, output_tokens: 1 } }
    return new Response(JSON.stringify(json), { status: 200, headers: { 'content-type': 'application/json' } })
  }) as typeof globalThis.fetch
  return { bodies, fetch }
}

const price = { input: 1, output: 1 }
const ask = { system: 's', messages: [{ role: 'user' as const, text: 'hi' }], tools: [], maxTokens: 100 }

describe('thinking effort', () => {
  it('sends reasoning_effort to an OpenAI model on chat/completions', async () => {
    const c = capture('openai')
    await aiSdkClient(ONEPROVIDER_OPENAI, 'gpt-5.6-terra', price, undefined, 'high', c.fetch).step(ask as any)
    expect(c.bodies[0].model).toBe('gpt-5.6-terra')
    expect(c.bodies[0].reasoning_effort).toBe('high')
  })

  it('sends Max as xhigh', async () => {
    const c = capture('openai')
    await aiSdkClient(ONEPROVIDER_OPENAI, 'gpt-6-sol', price, undefined, 'xhigh', c.fetch).step(ask as any)
    expect(c.bodies[0].reasoning_effort).toBe('xhigh')
  })

  it('sends nothing extra when no effort is chosen', async () => {
    const c = capture('openai')
    await aiSdkClient(ONEPROVIDER_OPENAI, 'gpt-5.6-terra', price, undefined, undefined, c.fetch).step(ask as any)
    expect(c.bodies[0].reasoning_effort).toBeUndefined()
  })

  it('never sends an effort to Claude (OneProvider refuses it; Claude thinks via its -thinking model)', async () => {
    expect(effortFor(ONEPROVIDER_ANTHROPIC, 'high')).toBeUndefined()
    const c = capture('anthropic')
    await aiSdkClient(ONEPROVIDER_ANTHROPIC, 'claude-sonnet-5-thinking', price, undefined, 'high' as any, c.fetch).step(ask as any)
    expect(c.bodies[0].reasoning_effort).toBeUndefined()
    expect(c.bodies[0].model).toBe('claude-sonnet-5-thinking')
  })

  it('drops anything that is not a known level', () => {
    expect(effortFor(ONEPROVIDER_OPENAI, 'ultra')).toBeUndefined()
    expect(effortFor(ONEPROVIDER_OPENAI, 'low')).toBe('low')
  })
})
