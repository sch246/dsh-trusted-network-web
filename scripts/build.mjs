/** Validate this Bundle and its exact source contribution without producing artifacts. */
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'
import { managePatch } from './host-patch.mjs'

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
const result = managePatch({
  checkout,
  patchPath: path.join(packageDir, 'patches/deepseek-harness.patch'),
  mode: 'check',
})
console.log(`${manifest.name}: Bundle inputs verified; Host source is ${result.source} (${result.ownership})`)
