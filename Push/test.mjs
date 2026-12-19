import assert from 'node:assert/strict'
import {snapshot, changes} from './changes.mjs'
const first = snapshot([], [{id:'1',status:'working'}])
const last = snapshot([{approval:{id:'2',state:'pending'}}], [{id:'1',status:'done'}])
assert.deepEqual(changes(null,first),[])
assert.deepEqual(changes(first,last),['review','task'])
assert.deepEqual(changes(last,last),[])
assert.deepEqual(changes(last,first),[])
console.log('Notification transition tests passed')
