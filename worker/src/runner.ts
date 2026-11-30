import fs from 'node:fs/promises'
import path from 'node:path'
import { git } from './git.js'
import { runTurn, type HMessage, type ModelClient, type HarnessEvent, type TurnResult } from './ai/harness.js'
import { FileTools, toolsFor, ALLOWED_COMMANDS } from './ai/tools.js'
import { Budget } from './ai/spending.js'

export interface QuickBuildInput {
  projectDir: string
  message: string
  history: HMessage[]
  rules: string
  projectNotes: string
  milestoneId?: string
  model: ModelClient
  cheap?: ModelClient
  budget: Budget
  askFirst: boolean
  approve: (call: { name: string; input: Record<string, any> }) => Promise<boolean>
  runCommand: (cmd: string) => Promise<string>
  onEvent: (e: HarnessEvent) => void
  onLedger: (e: { model: string; usd: number; usage: unknown; approximate: boolean }) => void
  allowFileProtocol?: boolean
}

export interface QuickBuildResult extends TurnResult { commitSha?: string }

/**
 * Quick Build (build step 3): one reply that changes files becomes one commit and one checkpoint.
 * Commits inside a milestone carry the "Milestone: <id>" trailer (rule 24).
 */
export async function quickBuild(i: QuickBuildInput): Promise<QuickBuildResult> {
  const files = new FileTools(i.projectDir)
  const tools = toolsFor('build')
  const result = await runTurn({
    system: 'You are working on the owner\'s app in the project folder. Make the smallest change that does what the owner asked, then reply in one or two plain sentences.',
    protectedParts: [i.rules ? `Owner's Rules:\n${i.rules}` : '', i.projectNotes ? `Project notes (drafted by the assistant):\n${i.projectNotes}` : ''].filter(Boolean),
    history: [...i.history, { role: 'user', provenance: 'owner', text: i.message }],
    tools,
    model: i.model,
    cheap: i.cheap,
    budget: i.budget,
    approve: i.askFirst ? i.approve : undefined,
    onEvent: i.onEvent,
    onLedger: i.onLedger,
    execute: async ({ name, input }) => {
      switch (name) {
        case 'list_files': return files.list(input.dir ?? '.')
        case 'read_file': return files.read(input.path)
        case 'write_file': return files.write(input.path, input.content)
        case 'delete_file': return files.remove(input.path)
        case 'run_command': {
          const cmd = String(input.command).trim()
          if (!ALLOWED_COMMANDS.some((re) => re.test(cmd))) throw new Error('that command is not on the allow-list')
          return i.runCommand(cmd)
        }
        default: throw new Error(`no such tool ${name}`)
      }
    },
  })
  let commitSha: string | undefined
  if (result.writes > 0) {
    const g = (a: string[]) => git(i.projectDir, a, { allowFileProtocol: i.allowFileProtocol })
    await g(['add', '-A'])
    if (await g(['status', '--porcelain'])) {
      const subject = (i.message.split('\n')[0] || 'Change').slice(0, 72)
      const trailer = i.milestoneId ? `\n\nMilestone: ${i.milestoneId}` : ''
      await g(['commit', '-q', '-m', `${subject}${trailer}`])
      commitSha = await g(['rev-parse', 'HEAD'])
    }
  }
  return { ...result, commitSha }
}

/** A restore is a new commit that puts the files back as they were at a checkpoint (step 2). */
export async function restoreTo(projectDir: string, sha: string, opts: { allowFileProtocol?: boolean } = {}): Promise<string> {
  const g = (a: string[]) => git(projectDir, a, opts)
  if (!/^[0-9a-f]{7,40}$/.test(sha)) throw new Error('bad checkpoint id')
  await g(['rm', '-r', '-q', '--cached', '.'])
  for (const e of await fs.readdir(projectDir)) if (e !== '.git') await fs.rm(path.join(projectDir, e), { recursive: true, force: true })
  await g(['checkout', sha, '--', '.'])
  await g(['add', '-A'])
  await g(['commit', '-q', '--allow-empty', '-m', `Restore to ${sha.slice(0, 7)}`])
  return g(['rev-parse', 'HEAD'])
}

/** History sheet: one line per checkpoint. */
export async function history(projectDir: string, limit = 50, opts: { allowFileProtocol?: boolean } = {}) {
  const out = await git(projectDir, ['log', `-${limit}`, '--pretty=format:%H%x09%cI%x09%s'], opts)
  return out ? out.split('\n').map((l) => { const [sha, at, subject] = l.split('\t'); return { sha, at, subject } }) : []
}
