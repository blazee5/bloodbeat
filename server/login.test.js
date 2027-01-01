import assert from 'node:assert/strict'
import { beforeEach, test } from 'node:test'
import login from './login.js'

const CODE = { grant_type: 'authorization_code', code: 'c&1', code_verifier: 'v', redirect_uri: 'http://localhost:42870' }
let sent
let answer
let room

beforeEach(() => {
  sent = []
  answer = () => new Response('{"access_token":"t"}', { status: 200 })
  room = true
  globalThis.fetch = async (url, options) => {
    sent.push({ url, fields: Object.fromEntries(options.body) })
    return answer()
  }
})

const env = { CLIENT_ID: '7', CLIENT_SECRET: 'hidden', PLAYERS: { limit: async ({ key }) => ({ success: room && key === '1.2.3.4' }) } }
const ask = (fields, path = '/token', method = 'POST') =>
  login.fetch(new Request(`https://login.test${path}`, { method, headers: { 'cf-connecting-ip': '1.2.3.4' }, body: method === 'POST' ? new URLSearchParams(fields) : undefined }), env)

test('a code is traded with the secret the player never sees', async () => {
  const got = await ask(CODE)
  assert.equal(got.status, 200)
  assert.equal(await got.text(), '{"access_token":"t"}')
  assert.equal(got.headers.get('cache-control'), 'no-store')
  assert.deepEqual(sent, [{ url: 'https://osu.ppy.sh/oauth/token', fields: { ...CODE, client_id: '7', client_secret: 'hidden' } }])
})

test('a token is renewed, and nothing else of the request is passed on', async () => {
  await ask({ grant_type: 'refresh_token', refresh_token: 'r', client_id: '8', scope: '*' })
  assert.deepEqual(sent[0].fields, { grant_type: 'refresh_token', refresh_token: 'r', client_id: '7', client_secret: 'hidden' })
})

test('other requests never reach osu!', async () => {
  assert.equal((await ask({ grant_type: 'client_credentials', scope: 'public' })).status, 400)
  assert.equal((await ask({ ...CODE, code_verifier: '' })).status, 400)
  assert.equal((await ask({})).status, 400)
  assert.equal((await ask(CODE, '/')).status, 404)
  assert.equal((await ask(CODE, '/token', 'GET')).status, 404)
  assert.equal(sent.length, 0)
})

test('a player who asks too often waits without using up the limit of the others', async () => {
  room = false
  assert.equal((await ask(CODE)).status, 429)
  assert.equal(sent.length, 0)
})

test('refusals of osu! keep their meaning, a block of the server is not one of them', async () => {
  for (const [theirs, ours] of [[400, 400], [401, 401], [429, 429], [500, 500], [403, 502]]) {
    answer = () => new Response('{}', { status: theirs })
    assert.equal((await ask(CODE)).status, ours)
  }
})
