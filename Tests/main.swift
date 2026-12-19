import Foundation
var live = LiveText()
func feed(_ json: String) {
    if let event = Event.parse("data: " + json) { live.receive(event, thread: "a") }
}
assert(Event.parse(": keepalive") == nil)
assert(Event.parse("data: bad") == nil)
feed(#"{"type":"delta","threadId":"b","turnId":"1","text":"falsch"}"#)
assert(live.text.isEmpty)
feed(#"{"type":"delta","threadId":"a","turnId":"1","text":"Grüß "}"#)
feed(#"{"type":"delta","threadId":"a","turnId":"1","text":"dich!"}"#)
assert(live.text == "Grüß dich!")
feed(#"{"type":"delta","threadId":"a","turnId":"1","done":true}"#)
feed(#"{"type":"delta","threadId":"a","turnId":"1","text":"spät"}"#)
assert(live.text.isEmpty)
feed(#"{"type":"delta","threadId":"a","turnId":"1","streamId":"s2","text":"neu"}"#)
assert(live.text == "neu")
assert(Block.parse("## Titel\n- Text") == [.heading("Titel"), .line("• Text")])
assert(Block.parse("| A | B |\n|---|---|\n| 1 | 2 |") == [.table([["A","B"],["1","2"]])])
assert(Block.parse("```swift\nlet a = 1\n```") == [.code("let a = 1")])
assert(Block.parse("```\na") == [.code("a")])
print("Stream and Markdown tests passed")

for language in ["de", "de-DE", "de-AT", "de_CH", "DE-LU", "de-Latn-DE"] {
    assert(AppLanguage.select([language, "en"]) == "de")
}
for language in ["en", "en-GB", "fr-FR", "it-IT", "ja-JP", "deu", ""] {
    assert(AppLanguage.select([language, "de-AT"]) == "en")
}
assert(AppLanguage.select([]) == "en")
assert(L("Dateien", "Files") == (AppLanguage.code == "de" ? "Dateien" : "Files"))
print("Language tests passed")
live.reconcile(streams: ["s2"], completedTurns: [], saved: [:])
assert(live.text.isEmpty)
feed(#"{"type":"delta","threadId":"a","turnId":"1","streamId":"s2","text":"late"}"#)
assert(live.text.isEmpty)
feed(#"{"type":"delta","threadId":"a","turnId":"2","text":"Hallo"}"#)
feed(#"{"type":"delta","threadId":"a","turnId":"3","text":"Test"}"#)
assert(live.text == "Test")
live.reconcile(streams: [], completedTurns: ["2"], saved: ["3":["Testnachricht"]])
assert(live.text.isEmpty)
feed(#"{"type":"delta","threadId":"a","turnId":"4","text":"Test"}"#)
live.reconcile(streams: [], completedTurns: [], saved: ["3":["Test"]])
assert(live.text == "Test")
func canApprove(_ body: String?, _ cut: Bool, _ state: String) -> Bool {
    Approval(id: "a", state: state, title: "Test", app: "Example", slug: "demo",
             fields: [.init(label: "To", value: "test@example.invalid")], body: body, bodyCut: cut).reviewable
}
assert(!canApprove(nil, false, "pending"))
assert(!canApprove("Draft", true, "pending"))
assert(!canApprove("Draft", false, "expired"))
assert(canApprove("Draft", false, "pending"))
print("Stream reconciliation and approval tests passed")
assert(AppLanguage.resolve("de", ["en-US"]) == "de")
assert(AppLanguage.resolve("en", ["de-AT"]) == "en")
assert(AppLanguage.resolve("auto", ["de-AT"]) == "de")
assert(AppLanguage.resolve("auto", ["fr-FR","de"]) == "en")
assert(AppLanguage.resolve("invalid", []) == "en")
print("Manual language override tests passed")
