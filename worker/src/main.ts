import { createServer, VERSION } from './server.js'

/**
 * Entry point inside the E2B build computer. Restarted after every resume so the egress proxy's
 * CA is trusted (NODE_EXTRA_CA_CERTS=/etc/ssl/certs/ca-certificates.crt, rule 2).
 */
const secret = process.env.TEKCOR_WORKER_SECRET
if (!secret) {
  console.error('TEKCOR_WORKER_SECRET is missing')
  process.exit(1)
}
const port = Number(process.env.PORT ?? 8080)
const app = createServer(secret, {
  async route(method, path) {
    if (method === 'GET' && path === '/status') return { status: 200, body: { version: VERSION, sandbox: process.env.E2B_SANDBOX_ID ?? null } }
    return { status: 404, body: { error: 'no such endpoint' } }
  },
})
app.server.listen(port, () => console.log(`tekcor build computer ${VERSION} on ${port}`))
