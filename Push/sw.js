const texts={
  test:['Test erfolgreich.','Test successful.'],
  task:['Aufgabe abgeschlossen.','Task completed.'],
  ended:['Aufgabe abgebrochen oder fehlgeschlagen.','Task cancelled or failed.'],
  review:['Nod wartet auf deine Freigabe.','Nod needs your approval.'],
  input:['Nod hat eine Rückfrage.','Nod needs your input.']
}
self.addEventListener('push',event=>{
  const labels=texts[event.data?.text()]||['NodLight öffnen','Open NodLight']
  event.waitUntil(self.registration.showNotification('NodLight',{body:labels[self.navigator.language.startsWith('de')?0:1],icon:'/icon.png'}))
})
self.addEventListener('notificationclick',event=>{
  event.notification.close()
  event.waitUntil(self.clients.openWindow('/'))
})