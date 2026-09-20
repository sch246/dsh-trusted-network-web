/** Apply, recognize, or reverse only this package's exact Harness 0.1.6 contribution. */
import { createHash } from 'node:crypto'
import { execFileSync } from 'node:child_process'
import {
  existsSync, mkdirSync, readFileSync, realpathSync, renameSync, rmdirSync, unlinkSync, writeFileSync,
} from 'node:fs'
import { dirname, resolve } from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'

const BASELINE = 'ddefc45fbc7f8e46dd73185e68295696d1297887'
const PACKAGE = '@dsh-external/dsh-trusted-network-web'
const RECEIPT_NAME = 'dsh-trusted-network-web.patch-state'

function git(checkout, args) {
  return execFileSync('git', ['-C', checkout, ...args], {
    encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'],
  }).trim()
}

function accepts(checkout, patch, reverse) {
  try {
    git(checkout, ['apply', '--check', ...(reverse ? ['--reverse'] : []), patch])
    return true
  } catch (error) {
    if (error.status !== 1) throw error
    return false
  }
}

function readReceipt(path) {
  if (!existsSync(path)) return undefined
  const value = JSON.parse(readFileSync(path, 'utf8'))
  if (value.format !== 1 || value.package !== PACKAGE || value.baseline !== BASELINE
    || typeof value.patchSha256 !== 'string' || typeof value.hostRoot !== 'string'
    || typeof value.hostHead !== 'string' || typeof value.owned !== 'boolean'
    || !['applying', 'applied', 'removing'].includes(value.status)) {
    throw new Error('trusted-network-web: malformed Host receipt; preserve it for recovery')
  }
  return value
}

function saveReceipt(path, value) {
  const temporary = `${path}.${process.pid}.tmp`
  writeFileSync(temporary, `${JSON.stringify(value, null, 2)}\n`, { flag: 'wx', mode: 0o600 })
  try {
    renameSync(temporary, path)
  } finally {
    if (existsSync(temporary)) unlinkSync(temporary)
  }
}

function inspect(checkout, patch, receiptPath, patchSha256) {
  const head = git(checkout, ['rev-parse', 'HEAD'])
  try {
    git(checkout, ['merge-base', '--is-ancestor', BASELINE, head])
  } catch {
    throw new Error(`trusted-network-web: selected Host does not descend from official baseline ${BASELINE}`)
  }
  const receipt = readReceipt(receiptPath)
  if (receipt !== undefined && (receipt.patchSha256 !== patchSha256 || receipt.hostRoot !== checkout)) {
    throw new Error('trusted-network-web: receipt identifies another patch or checkout')
  }
  const forward = accepts(checkout, patch, false)
  const reverse = accepts(checkout, patch, true)
  if (reverse && !forward) return { source: 'present', receipt, head }
  if (forward && !reverse) {
    if (head !== BASELINE || (receipt !== undefined && (!receipt.owned || receipt.hostHead !== BASELINE))) {
      throw new Error(`trusted-network-web: patch may only be applied at exact baseline ${BASELINE}`)
    }
    return { source: 'absent', receipt, head }
  }
  throw new Error('trusted-network-web: Host contribution is partial or has drifted')
}

/**
 * Inspect or mutate this package's exact Host contribution.
 * @param options - explicit checkout, patch path, and operation.
 * @returns verified source and receipt ownership after the operation.
 */
export function managePatch({ checkout, patchPath, mode = 'check' }) {
  if (!['check', 'apply', 'remove-check', 'owner', 'remove'].includes(mode)) {
    throw new Error('trusted-network-web: unknown Host patch operation')
  }
  const hostRoot = realpathSync(checkout)
  if (realpathSync(git(hostRoot, ['rev-parse', '--show-toplevel'])) !== hostRoot) {
    throw new Error('trusted-network-web: DSH_CHECKOUT must name the Git checkout root')
  }
  const patch = realpathSync(patchPath)
  const patchSha256 = createHash('sha256').update(readFileSync(patch)).digest('hex')
  const receiptPath = resolve(hostRoot, git(hostRoot, ['rev-parse', '--git-path', RECEIPT_NAME]))

  if (mode === 'check') {
    const current = inspect(hostRoot, patch, receiptPath, patchSha256)
    if (current.receipt !== undefined && current.receipt.status !== 'applied') {
      throw new Error(`trusted-network-web: interrupted ${current.receipt.status} operation; resume it explicitly`)
    }
    return {
      source: current.source,
      ownership: current.receipt === undefined ? 'unrecorded' : current.receipt.owned ? 'setup' : 'external',
      baseline: BASELINE,
      patchSha256,
    }
  }

  if (mode === 'remove-check') {
    const current = inspect(hostRoot, patch, receiptPath, patchSha256)
    if (current.source !== 'present' || current.receipt?.status !== 'applied') {
      throw new Error('trusted-network-web: removal requires an exact applied receipt')
    }
    return {
      source: 'present', ownership: current.receipt.owned ? 'setup' : 'external', patchSha256,
    }
  }
  if (mode === 'owner') {
    const current = inspect(hostRoot, patch, receiptPath, patchSha256)
    if (current.receipt === undefined || current.receipt.status === 'applying'
      || (!current.receipt.owned && current.source !== 'present')) {
      throw new Error('trusted-network-web: removal requires an exact applied or removing receipt')
    }
    return current.receipt.owned
  }

  const lock = `${receiptPath}.lock`
  mkdirSync(lock, { mode: 0o700 })
  try {
    const current = inspect(hostRoot, patch, receiptPath, patchSha256)
    if (mode === 'apply') {
      if (current.receipt?.status === 'removing') {
        throw new Error('trusted-network-web: finish the interrupted removal first')
      }
      const receipt = current.receipt ?? {
        format: 1,
        package: PACKAGE,
        baseline: BASELINE,
        patchSha256,
        hostRoot,
        hostHead: current.head,
        owned: current.source === 'absent',
        status: 'applying',
      }
      if (current.source === 'absent') {
        saveReceipt(receiptPath, { ...receipt, owned: true, status: 'applying' })
        git(hostRoot, ['apply', patch])
      }
      if (!accepts(hostRoot, patch, true)) {
        throw new Error('trusted-network-web: applied contribution failed exact reverse verification')
      }
      saveReceipt(receiptPath, { ...receipt, status: 'applied' })
      return { source: 'present', ownership: receipt.owned ? 'setup' : 'external', patchSha256 }
    }

    if (current.receipt === undefined || current.receipt.status === 'applying') {
      throw new Error('trusted-network-web: removal requires an exact applied or removing receipt')
    }
    if (current.receipt.status === 'applied') {
      if (current.source !== 'present') {
        throw new Error('trusted-network-web: an applied receipt requires the exact Host contribution')
      }
      saveReceipt(receiptPath, { ...current.receipt, status: 'removing' })
    }
    if (current.receipt.owned) {
      if (current.source === 'present') git(hostRoot, ['apply', '--reverse', patch])
      if (!accepts(hostRoot, patch, false)) {
        throw new Error('trusted-network-web: reversed contribution failed exact forward verification')
      }
    } else if (current.source !== 'present') {
      throw new Error('trusted-network-web: externally owned contribution is no longer present')
    }
    unlinkSync(receiptPath)
    return {
      source: current.receipt.owned ? 'absent' : 'present',
      ownership: current.receipt.owned ? 'removed' : 'external',
      patchSha256,
    }
  } finally {
    rmdirSync(lock)
  }
}

if (process.argv[1] !== undefined && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  try {
    const checkout = process.env.DSH_CHECKOUT
    if (checkout === undefined || checkout === '') throw new Error('trusted-network-web: set DSH_CHECKOUT explicitly')
    const root = resolve(dirname(fileURLToPath(import.meta.url)), '..')
    const mode = (process.argv[2] ?? '--check').replace(/^--/, '')
    const result = managePatch({
      checkout,
      patchPath: resolve(root, 'packages/dsh-trusted-network-web/patches/deepseek-harness.patch'),
      mode,
    })
    console.log(typeof result === 'boolean' ? String(result) : JSON.stringify(result, null, 2))
  } catch (error) {
    console.error(error instanceof Error ? error.message : String(error))
    process.exitCode = 1
  }
}
