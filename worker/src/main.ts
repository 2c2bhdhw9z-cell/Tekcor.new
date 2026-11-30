import { createServer, VERSION } from './server.js'
import { createApp } from './app.js'

/**
 * Entry point inside the E2B build computer. Restarted after every resume so the egress proxy's
 * CA is trusted (NODE_EXTRA_CA_CERTS=/etc/ssl/certs/ca-certificates.crt, rule 2).
 * No keys live here: E2B's egress proxy adds them to requests for the allowed hosts.
 */
const secret = process.env.TEKCOR_WORKER_SECRET
if (!secret) {
  console.error('TEKCOR_WORKER_SECRET is missing')
  process.exit(1)
}
const port = Number(process.env.PORT ?? 8080)
let broadcast: (e: unknown) => void = () => {}
const app = createApp({
  root: process.env.TEKCOR_HOME ?? '/home/user/tekcor',
  broadcast: (e) => broadcast(e),
  fetchModels: async () => {
    const r = await fetch('https://api.oneprovider.dev/v1/models', { headers: { authorization: 'Bearer injected-by-e2b-egress-proxy' } })
    if (r.status === 401) return { error: 'Your OneProvider key is missing on the build computer. Open tekcor so it can set it again.' }
    return r.json()
  },
})
const srv = createServer(secret, {
  async route(method, path, body) {
    if (method === 'GET' && path === '/status') return { status: 200, body: { version: VERSION, sandbox: process.env.E2B_SANDBOX_ID ?? null } }
    return app.route(method, path, body)
  },
})
broadcast = srv.broadcast
srv.server.listen(port, () => console.log(`tekcor build computer ${VERSION} on ${port}`))
