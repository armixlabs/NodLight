import Foundation

struct Approval: Decodable, Equatable, Identifiable {
    struct Field: Decodable, Equatable { let label, value: String }
    let id, state, title, app, slug: String
    let fields: [Field]?
    let body: String?
    let bodyCut: Bool?
    var reviewable: Bool {
        guard state == "pending", bodyCut != true,
              let fields, !fields.isEmpty,
              let body, !body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        guard fields.contains(where: { ["to","channel"].contains($0.label.lowercased()) }) else { return false }
        return fields.allSatisfy { !$0.value.isEmpty && !$0.value.contains("…") && !$0.value.contains("...") }
    }
}

struct Decision: Encodable {
    let approvalId: String
    let approved: Bool
}
