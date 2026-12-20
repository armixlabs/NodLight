import {createHash} from 'node:crypto'
const hash = value => createHash('sha256').update(value).digest('hex')
const closed = new Set(['done','failed','cancelled'])
export function snapshot(messages, tasks) {
  if (!Array.isArray(messages) || !Array.isArray(tasks)) throw Error('Invalid response')
  const reviews = messages.filter(m => m.approval?.state === 'pending')
    .map(m => hash(m.approval.id || m.id))
  const jobs = Object.fromEntries(tasks.map(t => {
    if (!t.id || typeof t.status !== 'string') throw Error('Invalid task')
    return [hash(t.id), t.status]
  }))
  return {reviews, jobs}
}

export function changes(previous, current) {
  const events = []
  if (current.reviews.some(id => !previous?.reviews.includes(id))) events.push('review')
  for (const [id,status] of Object.entries(current.jobs)) {
    if (previous?.jobs[id] === status) continue
    if (status === 'needs_you') events.push('input')
    if (previous && closed.has(status)) events.push(status === 'done' ? 'task' : 'ended')
  }
  return [...new Set(events)]
}

// Persist pending categories before sending, acknowledge each independently.
export async function deliver(state, current, save, send) {
  const pending = new Set([...state.pending, ...changes(state.previous, current)])
  if (!current.reviews.length) pending.delete('review')
  if (!Object.values(current.jobs).includes('needs_you')) pending.delete('input')
  state.previous = current
  state.pending = [...pending]
  save(state)
  for (const kind of pending) {
    try { await send(kind) }
    catch { continue }
    state.pending = state.pending.filter(item => item !== kind)
    save(state)
  }
  return state.pending.length === 0
}
