import Foundation
let fixture = #"{"threadId":"t","messages":[{"id":"u","role":"user","text":"Hello","turnId":"x"},{"id":"a","role":"assistant","text":"Hello!","turnId":"x","streamId":"s","approval":{"id":"b","state":"pending","title":"Review","app":"Mail","slug":"mail","fields":[{"label":"To","value":"demo@example.invalid"}],"body":"Draft"}}],"turns":[{"id":"x","status":"succeeded","source":"user"}],"tasks":[]}"#
let snapshot = try JSONDecoder().decode(Snapshot.self, from: Data(fixture.utf8))
assert(!snapshot.running && snapshot.requests.count == 1)
var stream = LiveText()
stream.receive(Event.parse(#"data: {"type":"delta","turnId":"x","threadId":"t","streamId":"s","text":"Hello!"}"#)!, thread: "t")
assert(stream.text == "Hello!")
snapshot.reconcile(&stream)
assert(stream.text.isEmpty)
for url in ["http://localhost", "https://a@b", "https://test.invalid/api", "https://host?key=value"] {
    assert((try? Nod(url, token: "fake")) == nil)
}
let message = Nod.Outgoing(threadId: "t", chatClearedAt: nil, clientMessageId: "a", text: "hi", attachmentIds: [])
let bytes = try JSONEncoder().encode(message)
let object = try JSONSerialization.jsonObject(with: bytes) as! [String:Any]
assert(object["approvalAnswer"] == nil && object["replyToMessageId"] == nil)
print("Snapshot, authorization boundary and message format tests passed")
