import http from 'node:http'
import {readFileSync,writeFileSync,renameSync,statSync} from 'node:fs'
import {randomBytes} from 'node:crypto'
import {setTimeout as wait} from 'node:timers/promises'
import push from 'web-push'
import {snapshot,deliver} from './changes.mjs'

process.umask(0o077)
const dir = process.env.HOME + '/.nodlight-push/'
if (statSync(dir).mode & 0o077) throw Error('Use chmod 700 on ~/.nodlight-push')
const read = name => JSON.parse(readFileSync(dir+name,'utf8'))
function save(name,data) {
  writeFileSync(dir+name+'.tmp',JSON.stringify(data),{mode:0o600})
  renameSync(dir+name+'.tmp',dir+name)
}
if (process.argv[2]==='init') {
  const host = new URL(process.argv[3])
  const token = readFileSync(0,'utf8').trim()
  if(host.protocol!=='https:' || host.port || host.href!==host.origin+'/' || !token) throw Error('Expected HTTPS origin on port 443 and token')
  writeFileSync(dir+'config',JSON.stringify({host:host.origin,token,keys:push.generateVAPIDKeys(),code:randomBytes(12).toString('hex')}),{flag:'wx'})
  console.log('Setup complete')
  process.exit()
}
const {host,token,keys,code}=read('config')
const origin = host+':8443'
if(process.argv[2]==='code'){
  console.log(origin,code)
  process.exit()
}
push.setVapidDetails('https://armixlabs.com/',keys.publicKey,keys.privateKey)
let subscription, state={previous:null,pending:[]}
try { ({subscription,state}=read('device')) } catch(e){if(e.code!=='ENOENT')throw e}
let last
function persist(){
  const data={subscription,state}
  const json=JSON.stringify(data)
  if(json!==last){save('device',data);last=json}
}
function valid(s){
  const u=new URL(s.endpoint)
  return u.protocol==='https:' && !u.port && !u.username && !u.password &&
    (u.hostname==='web.push.apple.com'||u.hostname.endsWith('.push.apple.com')) &&
    typeof s.keys?.auth==='string' && typeof s.keys.p256dh==='string'
}
async function send(s,kind){
  if(!valid(s)) throw Error('Expected iPhone subscription')
  await push.sendNotification(s,kind,{TTL:900,urgency:'high',timeout:15000})
}
const assets = new Map([
  ['/', ['text/html',readFileSync(new URL('./index.html',import.meta.url))]],
  ['/app.js',['text/javascript',readFileSync(new URL('./app.js',import.meta.url))]],
  ['/sw.js',['text/javascript',readFileSync(new URL('./sw.js',import.meta.url))]],
  ['/icon.png',['image/png',readFileSync(new URL('../App/Assets.xcassets/NodMark.imageset/Mark.png',import.meta.url))]],
  ['/manifest.json',['application/manifest+json',JSON.stringify({name:'NodLight Push',short_name:'NodLight Push',display:'standalone',start_url:'/',icons:[{src:'/icon.png',sizes:'240x240',type:'image/png'}]})]],
  ['/key',['text/plain',keys.publicKey]]
])
let busy=false
const server=http.createServer(async(req,res)=>{
  res.setHeader('Cache-Control','no-store')
  res.setHeader('Content-Security-Policy',"default-src 'self'; style-src 'unsafe-inline'; frame-ancestors 'none'; base-uri 'none'")
  const asset=assets.get(req.url)
  if(req.method==='GET' && asset){res.writeHead(200,{'Content-Type':asset[0]+'; charset=utf-8'});return res.end(asset[1])}
  if(req.method!=='POST'||req.url!=='/pair'||req.headers.origin!==origin||req.headers['x-pair']!==code){
    res.writeHead(403);return res.end()
  }
  if(busy){res.writeHead(409);return res.end()}
  busy=true
  try {
    let raw=''
    for await(const part of req){raw+=part;if(raw.length>8192)throw Error()}
    const s=JSON.parse(raw)
    const candidate={endpoint:s.endpoint,keys:s.keys}
    if(subscription && subscription.endpoint!==s.endpoint){res.writeHead(409);return res.end()}
    await send(candidate,'test')
    subscription=candidate
    persist()
    res.end('OK')
  }catch{res.writeHead(400);res.end()}
  finally{busy=false}
})
async function get(path,owner){
  const headers={Authorization:'Bearer '+token}
  if(owner) headers['X-nod-Account']=owner
  const response=await fetch(host+'/api/'+path,{headers,redirect:'error',signal:AbortSignal.timeout(15000)})
  if(!response.ok)throw Error()
  return response.json()
}
async function poll(){
  const owner=(await get('session')).user.id
  if(!owner)throw Error()
  const current=snapshot((await get('state',owner)).messages,await get('tasks',owner))
  if(!await deliver(state,current,persist,k=>send(subscription,k))) console.error('Push pending')
}
if(process.argv[2]==='check'){
  try{const id=(await get('session')).user.id;if(!id)throw Error();snapshot((await get('state',id)).messages,await get('tasks',id));console.log('Nod OK')}
  catch{console.error('Check Nod address, token and API');process.exit(1)}
  process.exit()
}
server.listen(8787,'127.0.0.1')
for(;;){
  if(subscription)try{await poll()}catch{console.error('Check Nod connection and local storage')}
  await wait(15000)
}
