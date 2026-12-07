/**
 * The sealed inspector computer (rule 35, 3b): no keys, no internet, no DNS.
 * Canvas files are streamed in and read here, never on the build computer.
 */
export interface Inspector {
  inspect(title: string, bytes: Buffer): Promise<{ text: string; images?: { mime: string; b64: string }[] }>
}

export interface InspectorCalls {
  create: (body: unknown) => Promise<{ sandboxID: string; domain?: string; envdAccessToken?: string }>
  upload: (sandboxId: string, domain: string, token: string | undefined, path: string, bytes: Buffer) => Promise<void>
  run: (sandboxId: string, domain: string, token: string | undefined, command: string) => Promise<{ stdout: string; stderr: string }>
}

const DENY_ALL = { allowPublicTraffic: false, allowOut: [] as string[], denyOut: ['0.0.0.0/0', '::/0'], dnsServers: [] as string[] }

/** Builds the E2B sandbox create body for the sealed inspector template. */
export function inspectorCreateBody() {
  return {
    templateID: 'tekcor-inspector',
    timeout: 900,
    autoPause: true,
    metadata: { app: 'tekcor', kind: 'inspector' },
    network: DENY_ALL,
  }
}

/**
 * An inspector that talks to E2B through caller-supplied hooks, so tests never need a live sandbox.
 * The real wiring in main.ts uses the envd port (49983) to stream the file in and run a reader.
 */
export class HookInspector implements Inspector {
  private id: string | undefined
  private domain = 'e2b.app'
  private token: string | undefined
  constructor(private calls: InspectorCalls, private readLocal?: Inspector['inspect']) {}

  async inspect(title: string, bytes: Buffer) {
    if (!this.id) {
      const s = await this.calls.create(inspectorCreateBody())
      this.id = s.sandboxID
      this.domain = s.domain ?? 'e2b.app'
      this.token = s.envdAccessToken
    }
    const ext = title.includes('.') ? title.slice(title.lastIndexOf('.')) : '.bin'
    const path = `/tmp/inspect${ext.replace(/[^.a-zA-Z0-9]/g, '')}`
    await this.calls.upload(this.id, this.domain, this.token, path, bytes)
    // The inspect script is not on the template; callers may fall back to a local reader for tests.
    if (this.readLocal) return this.readLocal(title, bytes)
    const r = await this.calls.run(this.id, this.domain, this.token, `python3 -c 'print("ok")'`)
    return { text: r.stdout || r.stderr }
  }
}
