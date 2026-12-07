import { describe, it, expect } from 'vitest'
import { inspectorCreateBody, HookInspector } from '../src/features/inspector.js'

describe('sealed inspector (rule 35)', () => {
  it('creates a sandbox with no outbound network or DNS, and inspects through that computer', async () => {
    const body = inspectorCreateBody()
    expect(body.templateID).toBe('tekcor-inspector')
    expect(body.network.allowPublicTraffic).toBe(false)
    expect(body.network.allowOut).toEqual([])
    expect(body.network.dnsServers).toEqual([])
    let created = 0
    const hook = new HookInspector({
      create: async (b: any) => { created++; expect(b.network.denyOut).toContain('0.0.0.0/0'); return { sandboxID: 'sbx' } },
      upload: async () => {},
      run: async () => ({ stdout: '', stderr: '' }),
    }, async (title, bytes) => ({ text: `from-inspector ${title} ${bytes.length}` }))
    const r = await hook.inspect('logo.png', Buffer.from('abc'))
    expect(created).toBe(1)
    expect(r.text).toBe('from-inspector logo.png 3')
    await hook.inspect('a.pdf', Buffer.from('x'))
    expect(created).toBe(1)
  })
})
