// The connector gateway of a server for one person runs as its own unit (taskdesk-gateway@taskdesk), not inside
// taskdesk.service, where every restart of Taskdesk (an update) ended it and the sessions lost their connectors.
import { test } from 'node:test'
import assert from 'node:assert/strict'
import { spawnSync } from 'node:child_process'
import fs from 'node:fs'
import path from 'node:path'

const DIR = path.dirname(new URL(import.meta.url).pathname)
const SCRIPT = path.join(DIR, 'person-gateway.sh')
const asRoot = process.getuid?.() === 0

function run(user) {
  return spawnSync('bash', [SCRIPT, user], { env: { PATH: process.env.PATH }, encoding: 'utf8' })
}

test('person-gateway.sh takes the one-person service user taskdesk as well as td-<person>', { skip: asRoot }, () => {
  for (const u of ['taskdesk', 'td-alice']) {
    const r = run(u)
    assert.notEqual(r.status, 0)
    assert.match(r.stdout, /Run it as root/, `${u} passes the user check and stops only at the root check`)
  }
})

test('person-gateway.sh refuses other users', () => {
  for (const u of ['root', 'alice', 'td-', 'taskdesk2', '']) {
    const r = run(u)
    assert.notEqual(r.status, 0)
    assert.match(r.stdout, /Usage: .* td-<person>\|taskdesk/, `${JSON.stringify(u)} is refused`)
  }
})

test('install-server.sh starts the gateway unit of the service user once it has a gateway.json', () => {
  const s = fs.readFileSync(path.join(DIR, 'install-server.sh'), 'utf8')
  assert.match(s, /if \[ -f "\$HOME_DIR\/\.config\/taskdesk\/gateway\.json" \]; then\n\s+"\$APP\/scripts\/person-gateway\.sh" "\$USER_NAME"/)
  assert.match(s, /^USER_NAME=taskdesk$/m)
})
