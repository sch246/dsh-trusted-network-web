/** Validate this Bundle and its source contribution against the selected Harness checkout. */
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'
import { spawnSync } from 'node:child_process'

const root = fileURLToPath(new URL('../', import.meta.url))
const packageDir = path.join(root, 'packages', 'dsh-trusted-network-web')
const manifest = JSON.parse(fs.readFileSync(path.join(packageDir, 'package.json'), 'utf8'))
if (process.argv.length > 3 || (process.argv[2] !== undefined && process.argv[2] !== '--check')) {
  throw new Error('Usage: node scripts/build.mjs [--check]')
}
const checkout = process.env.DSH_CHECKOUT
if (!checkout || !path.isAbsolute(checkout) || !fs.existsSync(path.join(checkout, 'packages'))) {
  throw new Error('Set DSH_CHECKOUT to an absolute Harness checkout')
}
for (const file of manifest.files) {
  if (!fs.existsSync(path.join(packageDir, file))) throw new Error(`Missing package input: ${file}`)
}
const patch = path.join(packageDir, 'patches/deepseek-harness.patch')
const check = (reverse) => spawnSync('git', ['apply', '--check', ...(reverse ? ['--reverse'] : []), patch], {
  cwd: checkout, encoding: 'utf8',
})
const present = check(true)
if (present.error) throw present.error
if (present.status !== 0) {
  const applicable = check(false)
  if (applicable.error) throw applicable.error
  if (applicable.status !== 0) throw new Error(`Host contribution neither applies nor reverses cleanly:\n${applicable.stderr}`)
}
console.log(`${manifest.name}: Bundle inputs and selected Host contribution verified; no compiled runtime`)
