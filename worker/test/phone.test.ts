import { describe, it, expect } from 'vitest'
import { startApp, scripted, money, show } from './helpers.js'
import { checkPhoneInput, phoneToolsFor, photoFolder } from '../src/features/phone.js'

const waitEvent = async (events: any[], type: string) => {
  for (let k = 0; k < 400; k++) {
    const e = events.find((x) => x.type === type)
    if (e) return e
    await new Promise((r) => setTimeout(r, 15))
  }
  throw new Error(`no ${type}`)
}

describe('On this iPhone', () => {
  it('only switched-on groups are offered, and inputs are checked before the phone sees them', () => {
    expect(phoneToolsFor(['calendar']).map((t) => t.name)).toEqual(['phone_calendar_events', 'phone_calendar_add'])
    expect(phoneToolsFor(['nope'])).toEqual([])
    expect(checkPhoneInput('phone_calendar_events', { from: '2026-12-01', to: '2027-03-01' })).toMatch(/31 days/)
    expect(checkPhoneInput('phone_calendar_events', { from: '2026-12-01', to: '2026-12-07' })).toBeNull()
    expect(photoFolder('../../etc/.ssh')).toBe('etc')
    expect(photoFolder(undefined)).toBe('public/photos')
  })

  it('a calendar read goes to the phone and its answer comes back as outside data', async () => {
    let seenResult = ''
    const t = await startApp({ model: () => scripted([
      (i) => ({ calls: [{ name: 'phone_calendar_events', input: { from: '2026-12-01', to: '2026-12-07' } }] }),
      (i) => { seenResult = JSON.stringify(i.messages.at(-1)); return { text: 'You have practice on Tuesday.' } },
    ]) })
    const q = await t.call('POST', '/quick-build', { slug: 'demo', message: "what's on this week?", phoneTools: ['calendar'], ...money })
    const req = await waitEvent(t.events, 'phone_request')
    expect(req.tool).toBe('phone_calendar_events')
    expect((await t.call('POST', `/phone/${req.requestId}`, { ok: true, result: 'Tue 2 Dec 18:00-19:30 Practice (Club)' })).status).toBe(200)
    const done = await t.waitFor(q.body.jobId)
    expect(done.type).toBe('done')
    expect(seenResult).toMatch(/<data source=/)
    expect(seenResult).toMatch(/Practice/)
    expect((await t.call('POST', `/phone/${req.requestId}`, { ok: true })).status).toBe(409)
    t.close()
  })

  it('picked photos are saved into the project without the phone tool being offered when switched off', async () => {
    let offered: string[] = []
    const t = await startApp({ model: () => scripted([
      (i) => { offered = i.tools.map((x) => x.name); return { calls: [{ name: 'phone_photos_pick', input: { reason: 'a hero photo' } }] } },
      () => ({ text: 'Saved it.' }),
    ]) })
    const q = await t.call('POST', '/quick-build', { slug: 'demo', message: 'use one of my photos as the hero', phoneTools: ['photos'], ...money })
    const req = await waitEvent(t.events, 'phone_request')
    await t.call('POST', `/phone/${req.requestId}`, { ok: true, files: [{ name: 'IMG_0001.HEIC', b64: Buffer.from('jpegbytes').toString('base64') }] })
    await t.waitFor(q.body.jobId)
    expect(offered).toContain('phone_photos_pick')
    expect(offered).not.toContain('phone_calendar_events')
    expect(show(t.projBare, 'main:public/photos/img-0001.jpg')).toBe('jpegbytes')
    t.close()
  })
})
