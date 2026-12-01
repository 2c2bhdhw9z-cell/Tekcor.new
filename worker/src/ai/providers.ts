import { streamText, jsonSchema, tool, type ModelMessage, type LanguageModel } from 'ai'
import { createAnthropic } from '@ai-sdk/anthropic'
import { createOpenAI } from '@ai-sdk/openai'
import { createGoogleGenerativeAI } from '@ai-sdk/google'
import type { HMessage, ModelClient, StepResult } from './harness.js'
import type { Price } from './spending.js'
import type { ToolSpec } from './tools.js'
import { checkPublicHttps } from '../security/urls.js'

/** Rule 10: a connection is a preset or custom, with a protocol and a base URL. */
export interface Connection {
  id: string
  preset: 'oneprovider' | 'openrouter' | 'anthropic' | 'openai' | 'google' | 'custom'
  protocol: 'anthropic' | 'openai' | 'google'
  baseURL: string
}

export const ONEPROVIDER_ANTHROPIC: Connection = { id: 'oneprovider', preset: 'oneprovider', protocol: 'anthropic', baseURL: 'https://api.oneprovider.dev/v1' }
export const ONEPROVIDER_OPENAI: Connection = { id: 'oneprovider-openai', preset: 'oneprovider', protocol: 'openai', baseURL: 'https://api.oneprovider.dev/v1' }

/**
 * The key is NOT here. On E2B the egress proxy adds it to every request to the AI host (rule 1),
 * so the SDK gets a placeholder that the proxy replaces.
 */
const PLACEHOLDER_KEY = 'injected-by-e2b-egress-proxy'

export function languageModel(c: Connection, modelId: string, apiKey = process.env.TEKCOR_DEV_AI_KEY ?? PLACEHOLDER_KEY, fetch?: typeof globalThis.fetch): LanguageModel {
  const bad = checkPublicHttps(c.baseURL)
  if (bad) throw new Error(`connection ${c.id}: ${bad}`)
  switch (c.protocol) {
    case 'anthropic': return createAnthropic({ baseURL: c.baseURL, apiKey, fetch })(modelId)
    case 'openai': return createOpenAI({ baseURL: c.baseURL, apiKey, fetch }).chat(modelId)
    case 'google': return createGoogleGenerativeAI({ baseURL: c.baseURL, apiKey, fetch })(modelId)
  }
}

export function toModelMessages(history: HMessage[]): ModelMessage[] {
  const out: ModelMessage[] = []
  for (const m of history) {
    if (m.role === 'user') {
      if (m.images?.length) out.push({ role: 'user', content: [{ type: 'text', text: m.text }, ...m.images.map((i) => ({ type: 'image', image: i.b64, mediaType: i.mime }))] } as ModelMessage)
      else out.push({ role: 'user', content: m.text })
    }
    else if (m.role === 'assistant') {
      const parts: any[] = []
      if (m.text) parts.push({ type: 'text', text: m.text })
      for (const c of m.toolCalls ?? []) parts.push({ type: 'tool-call', toolCallId: c.id, toolName: c.name, input: c.input })
      out.push({ role: 'assistant', content: parts.length ? parts : '' } as ModelMessage)
    } else {
      out.push({ role: 'tool', content: [{ type: 'tool-result', toolCallId: m.toolCallId, toolName: m.toolName, output: { type: m.isError ? 'error-text' : 'text', value: m.result } }] } as ModelMessage)
    }
  }
  return out
}

/** Tools are given to the model without execute, so the harness runs (and checks) every call itself. */
function sdkTools(tools: ToolSpec[]) {
  return Object.fromEntries(tools.map((t) => [t.name, tool({ description: t.description, inputSchema: jsonSchema(t.input as any) })]))
}

/**
 * How hard the AI thinks. OpenAI models: `reasoning_effort` on /v1/chat/completions (low, medium, high, xhigh).
 * Claude: Anthropic's `output_config.effort` on /v1/messages (low, medium, high, xhigh, max), which OneProvider
 * passes through as-is. The phone only sends a level the chosen model takes.
 */
export type Effort = 'low' | 'medium' | 'high' | 'xhigh' | 'max'
const OPENAI_EFFORTS: Effort[] = ['low', 'medium', 'high', 'xhigh']
const CLAUDE_EFFORTS: Effort[] = ['low', 'medium', 'high', 'xhigh', 'max']

/** A known level for this connection's protocol, or nothing. */
export function effortFor(c: Connection, effort: unknown): Effort | undefined {
  const allowed = c.protocol === 'openai' ? OPENAI_EFFORTS : c.protocol === 'anthropic' ? CLAUDE_EFFORTS : []
  return allowed.includes(effort as Effort) ? (effort as Effort) : undefined
}

/** The provider options generateText gets for that level. */
export function reasoningOptions(c: Connection, effort?: Effort): Record<string, Record<string, string | boolean>> | undefined {
  const e = effortFor(c, effort)
  if (!e) return undefined
  return c.protocol === 'openai' ? { openai: { reasoningEffort: e, forceReasoning: true } } : { anthropic: { effort: e } }
}

/** Thinking tokens count against max_tokens, so higher levels get more room (and the spending check reserves for it). */
export function replyBudgetFor(effort?: Effort): number | undefined {
  return effort === 'max' || effort === 'xhigh' ? 32_000 : effort === 'high' ? 16_000 : undefined
}

export function aiSdkClient(c: Connection, modelId: string, price: Price, contextWindow?: number, effort?: Effort, fetch?: typeof globalThis.fetch): ModelClient {
  const model = languageModel(c, modelId, undefined, fetch)
  const providerOptions = reasoningOptions(c, effort)
  return {
    id: modelId,
    price,
    contextWindow,
    replyBudget: replyBudgetFor(effortFor(c, effort)),
    async step({ system, messages, tools, maxTokens }): Promise<StepResult> {
      // Streamed: OneProvider cuts off a non-streamed request that hasn't started answering in 6 minutes,
      // which a high thinking level can reach. Errors keep their HTTP status for classifyProviderError.
      let failure: unknown
      const s = streamText({
        model,
        system,
        messages: toModelMessages(messages),
        tools: tools.length ? sdkTools(tools) : undefined,
        maxOutputTokens: maxTokens,
        maxRetries: 1,
        ...(providerOptions ? { providerOptions } : {}),
        onError: ({ error }) => { failure ??= (error as any)?.lastError ?? error },
      })
      let r: { text: string; toolCalls: any[]; usage: any; finishReason: string }
      try {
        const [text, toolCalls, usage, finishReason] = await Promise.all([s.text, s.toolCalls, s.usage, s.finishReason])
        r = { text, toolCalls, usage, finishReason }
      } catch (e) { throw failure ?? (e as any)?.lastError ?? e }
      if (failure) throw failure
      const u = r.usage
      return {
        text: r.text,
        toolCalls: r.toolCalls.map((tc: any) => ({ id: tc.toolCallId, name: tc.toolName, input: tc.input })),
        usage: {
          input: u.inputTokenDetails?.noCacheTokens ?? u.inputTokens ?? 0,
          output: u.outputTokens ?? 0,
          cacheRead: u.inputTokenDetails?.cacheReadTokens ?? 0,
          cacheWrite: u.inputTokenDetails?.cacheWriteTokens ?? 0,
        },
        finish: r.finishReason === 'tool-calls' ? 'tool_calls' : r.finishReason === 'length' ? 'length' : 'stop',
      }
    },
  }
}

/** Rule 56: OneProvider's errors told apart. */
export type ProviderProblem = 'balance_empty' | 'rate_limited' | 'key_expired' | 'key_invalid' | 'other'

export function classifyProviderError(status: number, body: any, headers: Record<string, string> = {}): ProviderProblem {
  const h = Object.fromEntries(Object.entries(headers).map(([k, v]) => [k.toLowerCase(), v]))
  const err = body?.error ?? {}
  if (status === 429) {
    if (err.type === 'insufficient_balance' || err.code === 'insufficient_quota' || h['x-should-retry'] === 'false') return 'balance_empty'
    return 'rate_limited'
  }
  if (status === 403 && String(err.message ?? '').toLowerCase().includes('expired')) return 'key_expired'
  if (status === 401) return 'key_invalid'
  return 'other'
}

export const PLAIN_PROBLEM: Record<ProviderProblem, string> = {
  balance_empty: 'Your OneProvider balance is empty. Top it up, then tap Carry on.',
  rate_limited: 'OneProvider asked tekcor to wait a moment. It will try again by itself.',
  key_expired: 'Your OneProvider key has expired. Extend it in OneProvider\'s cabinet or paste a new one.',
  key_invalid: 'OneProvider didn\'t accept the key. If you just changed it, open tekcor so it can update the locked copy.',
  other: 'The AI service had a problem. tekcor will try once more.',
}

/** Rule 13: roles. */
export interface Roles { planner: string; builder: string; cheap: string; image?: string; fallback?: string }
