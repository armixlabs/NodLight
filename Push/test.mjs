import assert from 'node:assert/strict'
import {snapshot, changes, deliver} from './changes.mjs'
const first = snapshot([], [{id:'1',status:'working'}])
const last = snapshot([{approval:{id:'2',state:'pending'}}], [{id:'1',status:'done'}])
assert.deepEqual(changes(null,first),[])
assert.deepEqual(changes(first,last),['review','task'])
assert.deepEqual(changes(last,last),[])
assert.deepEqual(changes(last,first),[])

const input = snapshot([], [{id:'2',status:'needs_you'}])
assert.deepEqual(changes(null,last),['review'])
assert.deepEqual(changes(null,input),['input'])
assert.deepEqual(changes(first,input),['input'])
assert.deepEqual(changes(input,input),[])
assert.deepEqual(changes(null,snapshot([], [{id:'3',status:'done'}])),[])
assert.deepEqual(changes(first,snapshot([], [{id:'3',status:'done'}])),['task'])
assert.deepEqual(changes(first,snapshot([], [{id:'1',status:'failed'}])),['ended'])
let disk
const save = state => {disk = JSON.stringify(state)}
const sent = []
assert.equal(await deliver({previous:first,pending:[]},last,save,async k=>{
  if(k==='review') throw Error('offline')
  sent.push(k)
}),false)
const restart = JSON.parse(disk)
assert.deepEqual(restart.pending,['review'])
assert.equal(await deliver(restart,last,save,async k=>sent.push(k)),true)
assert.deepEqual(sent,['task','review'])
await deliver({previous:last,pending:['input','review']},first,save,async k=>sent.push(k))
assert.deepEqual(sent,['task','review'])
assert.ok(!JSON.stringify(snapshot([{approval:{id:'private',state:'pending'}}],[{id:'secret',status:'working',title:'private'}])).match(/private|secret/))
console.log('Push tests passed')
