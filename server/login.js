const TOKEN = 'https://osu.ppy.sh/oauth/token'
const KINDS = new Map([
  ['authorization_code', ['code', 'code_verifier', 'redirect_uri']],
  ['refresh_token', ['refresh_token']],
])

export default {
  async fetch(request, env) {
    if (request.method !== 'POST' || new URL(request.url).pathname !== '/token') return new Response(null, { status: 404 })
    const { success } = await env.PLAYERS.limit({ key: request.headers.get('cf-connecting-ip') })
    if (!success) return new Response(null, { status: 429 })
    const given = new URLSearchParams(await request.text())
    const kind = given.get('grant_type')
    const names = KINDS.get(kind)
    if (!names || names.some(name => !given.get(name))) return new Response(null, { status: 400 })
    const body = new URLSearchParams({ client_id: env.CLIENT_ID, client_secret: env.CLIENT_SECRET, grant_type: kind })
    for (const name of names) body.set(name, given.get(name))
    const answer = await fetch(TOKEN, { method: 'POST', headers: { accept: 'application/json' }, body })
    const status = answer.status === 403 ? 502 : answer.status
    return new Response(answer.body, { status, headers: { 'content-type': 'application/json', 'cache-control': 'no-store' } })
  },
}
