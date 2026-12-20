// ARMIX Labs · Optional single-device APNs provider for Node.js 22+
import {connect} from 'node:http2'
import {readFileSync, statSync, writeFileSync, renameSync} from 'node:fs'
import {createPrivateKey, sign, createHash} from 'node:crypto'
import {setTimeout as wait} from 'node:timers/promises'
import {snapshot, deliver} from './changes.mjs'

const filename = process.argv[2]
function privateFile(path) {
  if (!path || (statSync(path).mode & 0o077)) throw Error('Private file required (chmod 600)')
  return readFileSync(path, 'utf8')
}
let config
try { config = JSON.parse(privateFile(filename)) }
catch { throw Error('Check config path, permissions and JSON') }
const {host, nodToken, keyFile, team, keyId, device, environment} = config
const topic = config.topic ?? 'com.armixlabs.NodLight'
if (!/^[A-Za-z0-9.-]+$/.test(topic)) throw Error('Invalid topic')
const origin = new URL(host)
if (origin.origin !== host || origin.protocol !== 'https:' || !nodToken ||
    !/^[a-f0-9]{32,512}$/i.test(device) || !/^[A-Z0-9]{10}$/.test(team) ||
    !/^[A-Z0-9]{10}$/.test(keyId) || !['sandbox','production'].includes(environment)) {
  throw Error('Invalid configuration')
}
const key = createPrivateKey(privateFile(keyFile))
const endpoint = environment === 'production' ? 'https://api.push.apple.com' : 'https://api.sandbox.push.apple.com'
let auth, issued = 0
const encode = value => Buffer.from(JSON.stringify(value)).toString('base64url')
function authorization() {
  const now = Math.floor(Date.now()/1000)
  if (auth && now - issued < 2400) return auth
  const head = encode({alg:'ES256',kid:keyId}) + '.' + encode({iss:team,iat:now})
  auth = 'bearer ' + head + '.' + sign('sha256',Buffer.from(head),{key,dsaEncoding:'ieee-p1363'}).toString('base64url')
  issued = now
  return auth
}
function notify(kind) {
  return new Promise((resolve,reject) => {
    const client = connect(endpoint)
    const timeout = setTimeout(() => finish(0),15000)
    function finish(status) {
      clearTimeout(timeout)
      client.destroy()
      if (status === 200) resolve()
      else reject(Error('APNs status ' + status))
    }
    client.once('error', () => finish(0))
    const req = client.request({
      ':method':'POST', ':path':'/3/device/'+device, authorization:authorization(),
      'apns-topic':topic,'apns-push-type':'alert',
      'apns-expiration':String(Math.floor(Date.now()/1000)+900), 'apns-collapse-id':'nodlight-'+kind
    })
    req.once('error', () => finish(0))
    req.once('response', h => finish(h[':status']))
    req.end(JSON.stringify({aps:{alert:{title:'NodLight','loc-key':({task:'TASK_DONE',ended:'TASK_ENDED',input:'INPUT_READY',review:'REVIEW_READY',test:'PUSH_TEST'})[kind]},sound:'default'}}))
  })
}
async function get(path, account) {
  const headers = {Authorization:'Bearer '+nodToken}
  if (account) headers['X-nod-Account'] = account
  const response = await fetch(new URL(path,origin),{headers,redirect:'error',signal:AbortSignal.timeout(15000)})
  if (!response.ok) throw Error('Nod unavailable')
  return response.json()
}
if (process.argv[3] === '--test') {
  await notify('test')
  console.log('APNs accepted test notification')
  process.exit(0)
}
let delay = 15000, state, last
function save(value) {
  const json = JSON.stringify(value)
  if (last === json) return
  const tmp = filename + '.state.' + process.pid
  writeFileSync(tmp,json,{mode:0o600})
  renameSync(tmp,filename+'.state')
  last = json
}
for (;;) {
  try {
    if (!state) {
      const owner = (await get('/api/session')).user.id
      if (!owner) throw Error('Account missing')
      const scope = createHash('sha256').update(JSON.stringify([host,owner,device,topic,environment])).digest('hex')
      let saved
      try { saved = JSON.parse(privateFile(filename+'.state')) }
      catch (e) { if (e.code !== 'ENOENT') throw e }
      state = saved?.scope === scope ? saved : {scope,previous:null,pending:[]}
      state.owner = owner
      Object.defineProperty(state,'owner',{enumerable:false})
      console.log('NodLight: session ready')
    }
    const current = snapshot((await get('/api/state',state.owner)).messages,await get('/api/tasks',state.owner))
    const ok = await deliver(state,current,save,notify)
    if (!ok) console.error('NodLight: APNs delivery pending. Check device, key, topic and environment.')
    delay = 15000
  } catch {
    state = null
    last = null
    console.error('NodLight: check Nod connection, credentials and private state directory.')
    delay = Math.min(delay*2,300000)
  }
  await wait(delay)
}
