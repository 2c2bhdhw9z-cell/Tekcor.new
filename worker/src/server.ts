import http from 'node:http'
import { WebSocketServer, type WebSocket } from 'ws'
import { secretMatches } from './auth.js'

export const VERSION = '0.1.0'

export interface Handlers {
  route(method: string, path: string, body: any): Promise<{ status: number; body: unknown }>
}

/**
 * The build computer's service: authenticated HTTP plus a WebSocket for live progress.
 * The sandbox itself refuses outside traffic without E2B's traffic token (allowPublicTraffic: false);
 * this secret is a second lock, compared in constant time.
 */
export function createServer(secret: string, handlers: Handlers) {
  const sockets = new Set<WebSocket>()
  const server = http.createServer(async (req, res) => {
    const url = new URL(req.url ?? '/', 'http://localhost')
    if (url.pathname === '/health') {
      res.writeHead(200, { 'content-type': 'application/json' })
      res.end(JSON.stringify({ ok: true, version: VERSION }))
      return
    }
    if (!secretMatches(req.headers['x-tekcor-secret'], secret)) {
      res.writeHead(401, { 'content-type': 'application/json' })
      res.end(JSON.stringify({ error: 'not allowed' }))
      return
    }
    let raw = ''
    for await (const chunk of req) { raw += chunk; if (raw.length > 5_000_000) { res.writeHead(413); res.end(); return } }
    let body: any = undefined
    try { body = raw ? JSON.parse(raw) : undefined } catch { res.writeHead(400); res.end(JSON.stringify({ error: 'bad json' })); return }
    try {
      const r = await handlers.route(req.method ?? 'GET', url.pathname, body)
      res.writeHead(r.status, { 'content-type': 'application/json' })
      res.end(JSON.stringify(r.body))
    } catch (e) {
      res.writeHead(500, { 'content-type': 'application/json' })
      res.end(JSON.stringify({ error: 'Something went wrong on your build computer.' }))
    }
  })
  const wss = new WebSocketServer({ noServer: true })
  server.on('upgrade', (req, socket, head) => {
    if (!secretMatches(req.headers['x-tekcor-secret'], secret)) { socket.write('HTTP/1.1 401 Unauthorized\r\n\r\n'); socket.destroy(); return }
    wss.handleUpgrade(req, socket, head, (ws) => {
      sockets.add(ws)
      ws.on('close', () => sockets.delete(ws))
    })
  })
  return {
    server,
    broadcast(event: unknown) {
      const s = JSON.stringify(event)
      for (const ws of sockets) if (ws.readyState === ws.OPEN) ws.send(s)
    },
    get clients() { return sockets.size },
  }
}
