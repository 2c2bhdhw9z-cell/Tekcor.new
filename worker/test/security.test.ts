import { describe, it, expect } from 'vitest'
import fs from 'node:fs'
import os from 'node:os'
import path from 'node:path'
import { safeProjectPath, PathError } from '../src/security/paths.js'
import { scrub, containsSecret, isSecretFile } from '../src/security/scrub.js'
import { checkPublicHttps } from '../src/security/urls.js'
import { secretMatches, checkApproval, actionHash } from '../src/auth.js'

describe('protected paths (rule 51)', () => {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'tk-'))
  it('allows normal files', () => {
    expect(safeProjectPath(root, 'src/App.tsx', { forWrite: true })).toBe(path.join(root, 'src/App.tsx'))
  })
  it.each(['../x', '/etc/passwd', 'a/../../b', '.git/config', '.github/workflows/x.yml', '.tekcor/rules.md', '.tekcor/hooks.json', 'supabase/migrations/1.sql'])(
    'refuses %s for writes', (p) => { expect(() => safeProjectPath(root, p, { forWrite: true })).toThrow(PathError) })
  it('lets the AI read rules.md but not write it', () => {
    expect(() => safeProjectPath(root, '.tekcor/rules.md', { forWrite: false })).not.toThrow()
  })
  it('refuses paths through symlinks', () => {
    fs.symlinkSync('/etc', path.join(root, 'link'))
    expect(() => safeProjectPath(root, 'link/passwd', { forWrite: false })).toThrow(/symlink/)
  })
})

describe('secret scrubbing (rule 1, 16)', () => {
  it('removes keys', () => {
    const s = scrub('key sk-abcdefghijklmnopqrstuvwx and ghp_abcdefghijklmnopqrstuvwxyz12 and e2b_abcdefghijklmnopqrstuvwxyz')
    expect(s).not.toMatch(/sk-abc|ghp_|e2b_/)
    expect(containsSecret('please make the buttons bigger')).toBe(false)
    expect(scrub('password: hunter2hunter2hunter2')).toBe('password: [secret removed]')
  })
  it('never sends .env files', () => {
    expect(isSecretFile('.env')).toBe(true)
    expect(isSecretFile('app/.env.local')).toBe(true)
    expect(isSecretFile('src/env.ts')).toBe(false)
  })
})

describe('urls (rule 11)', () => {
  it('https and public only', () => {
    expect(checkPublicHttps('https://api.oneprovider.dev/v1')).toBeNull()
    expect(checkPublicHttps('http://api.oneprovider.dev')).not.toBeNull()
    expect(checkPublicHttps('https://10.0.0.1')).not.toBeNull()
    expect(checkPublicHttps('https://[::1]/')).not.toBeNull()
    expect(checkPublicHttps('https://169.254.169.254/')).not.toBeNull()
  })
})

describe('auth and approvals (rule 2, 54)', () => {
  it('constant-time secret check', () => {
    expect(secretMatches('abc', 'abc')).toBe(true)
    expect(secretMatches('abd', 'abc')).toBe(false)
    expect(secretMatches(undefined, 'abc')).toBe(false)
    expect(secretMatches('abc', undefined)).toBe(false)
  })
  it('rejects stale, changed and lock-screen deletes', () => {
    const action = { tool: 'delete_file', path: 'a' }
    const req = { requestId: 'r1', expiresAt: 1000, actionHash: actionHash(action), deletesData: true }
    expect(checkApproval(req, { requestId: 'r1', actionHash: actionHash(action), fromLockScreen: false }, 500)).toEqual({ ok: true })
    expect(checkApproval(req, { requestId: 'r1', actionHash: actionHash(action), fromLockScreen: true }, 500).ok).toBe(false)
    expect(checkApproval(req, { requestId: 'r1', actionHash: actionHash(action), fromLockScreen: false }, 2000).ok).toBe(false)
    expect(checkApproval(req, { requestId: 'r1', actionHash: actionHash({ other: 1 }), fromLockScreen: false }, 500).ok).toBe(false)
  })
})
