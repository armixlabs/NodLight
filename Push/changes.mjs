export function snapshot(messages, tasks) {
  if (!Array.isArray(messages) || !Array.isArray(tasks)) throw Error('Invalid response')
  return {
    approvals: new Set(messages.filter(m => m.approval?.state === 'pending').map(m => m.approval.id)),
    jobs: new Map(tasks.map(t => [t.id, t.status]))
  }
}
export function changes(previous, current) {
  if (!previous) return []
  const result = []
  if ([...current.approvals].some(id => !previous.approvals.has(id))) result.push('review')
  const closed = new Set(['done', 'cancelled', 'failed'])
  if ([...current.jobs].some(([id, status]) => closed.has(status) && previous.jobs.has(id) && !closed.has(previous.jobs.get(id)))) result.push('task')
  return result
}
