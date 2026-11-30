import { execFile } from 'node:child_process'
import { promisify } from 'node:util'

const run = promisify(execFile)

/** Rule 51: git always runs with hooks, fsmonitor, file protocol and submodules switched off. */
export const SAFE_FLAGS = ['-c', 'core.hooksPath=/dev/null', '-c', 'core.fsmonitor=false', '-c', 'protocol.file.allow=never']

export async function git(cwd: string, args: string[], opts: { allowFileProtocol?: boolean } = {}): Promise<string> {
  // Tests use local bare repos, which need the file protocol; production never does.
  const finalFlags = opts.allowFileProtocol
    ? ['-c', 'core.hooksPath=/dev/null', '-c', 'core.fsmonitor=false', '-c', 'protocol.file.allow=always']
    : SAFE_FLAGS
  const noSub = ['clone', 'fetch', 'pull'].includes(args[0]) ? ['--no-recurse-submodules'] : []
  const { stdout } = await run('git', [...finalFlags, ...args.slice(0, 1), ...noSub, ...args.slice(1)], {
    cwd,
    env: { ...process.env, GIT_TERMINAL_PROMPT: '0', GIT_AUTHOR_NAME: 'tekcor', GIT_AUTHOR_EMAIL: 'tekcor@users.noreply.github.com', GIT_COMMITTER_NAME: 'tekcor', GIT_COMMITTER_EMAIL: 'tekcor@users.noreply.github.com' },
    maxBuffer: 32 * 1024 * 1024,
  })
  return stdout.trim()
}

/**
 * The remote URL never carries a token (rule 42). On E2B the egress proxy adds the
 * pre-encoded "Authorization: Basic x-access-token:<token>" header for github.com.
 */
export function githubRemote(owner: string, repo: string): string {
  return `https://github.com/${owner}/${repo}.git`
}
