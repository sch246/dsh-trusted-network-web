/** Build only the Host and browser faces changed by this package's source contribution. */
import { existsSync } from 'node:fs'
import { resolve } from 'node:path'
import { spawnSync } from 'node:child_process'

const checkout = process.env.DSH_CHECKOUT
if (checkout === undefined || checkout === '' || !existsSync(resolve(checkout, 'packages'))) {
  throw new Error('trusted-network-web: set DSH_CHECKOUT to the prepared Harness checkout')
}

function run(script, args) {
  const result = spawnSync(process.execPath, [script, ...args], { cwd: checkout, stdio: 'inherit' })
  if (result.error) throw result.error
  if (result.status !== 0) process.exit(result.status ?? 1)
}

const tsc = resolve(checkout, 'node_modules/typescript/bin/tsc')
const tsdown = resolve(checkout, 'node_modules/tsdown/dist/run.mjs')
if (!existsSync(tsc) || !existsSync(tsdown)) {
  throw new Error('trusted-network-web: selected Host build tools are not prepared')
}

run(tsc, [
  '-b',
  'packages/client/connection/tsconfig.host.json',
  'packages/client/connection/tsconfig.client.json',
  'packages/api/gateway/tsconfig.client.json',
  'packages/client/ui-settings/tsconfig.json',
  'packages/client/ui-plugin-manager/tsconfig.json',
  '--pretty', 'false',
])
for (const [face, config] of [
  ['client', 'packages/client/connection/tsdown.config.ts'],
  ['client', 'packages/api/gateway/tsdown.config.ts'],
  ['client', 'packages/client/ui-settings/tsdown.config.ts'],
  ['client', 'packages/client/ui-plugin-manager/tsdown.config.ts'],
]) {
  run(tsdown, ['--env.DSH_BUILD_FACE', face, '--config', config])
}
console.log('trusted-network-web: affected Host and browser artifacts built')
