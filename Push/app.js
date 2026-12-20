const form=document.querySelector('form'), statusLine=document.querySelector('[role=status]')
async function setup(){
  if(!navigator.standalone && !matchMedia('(display-mode: standalone)').matches)return
  document.querySelector('#info').textContent='Hinweise für Aufgaben und Freigaben. Zum Antworten bitte NodLight öffnen.'
  await navigator.serviceWorker.register('/sw.js')
  const reg=await navigator.serviceWorker.ready
  const key=await (await fetch('/key')).text()
  form.hidden=false
  form.querySelector('button').disabled=false
  form.onsubmit=async e=>{
    e.preventDefault()
    try{
      if(await Notification.requestPermission()!=='granted')throw Error()
      const s=await reg.pushManager.subscribe({userVisibleOnly:true,applicationServerKey:key})
      const response=await fetch('/pair',{method:'POST',headers:{'X-Pair':form.querySelector('input').value.trim()},body:JSON.stringify(s)})
      if(!response.ok)throw Error()
      form.reset()
      statusLine.textContent='Test gesendet. Prüfe deine Mitteilungen.'
    }catch{statusLine.textContent='Prüfe Code, Mitteilungen und die Verbindung zum Mac.'}
  }
}
setup().catch(()=>statusLine.textContent='Tailscale, iOS-Version und Verbindung prüfen.')