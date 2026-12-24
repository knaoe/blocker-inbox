import Foundation

/// One decision waiting for a person, as described by `schema/item.schema.json`.
/// Only the fields this app shows are decoded; the rest are ignored.
struct BlockerItem: Codable, Identifiable, Hashable {
    enum Status: String, Codable {
        case open
        case done
    }

    struct Option: Codable, Identifiable, Hashable {
        let key: String
        let label: String
        let consequence: String

        var id: String { key }
    }

    struct Recommendation: Codable, Hashable {
        let key: String
        let reason: String
    }

    struct Evidence: Codable, Hashable {
        let label: String
        let url: URL
    }

    let id: String
    let rev: Int
    let status: Status
    let title: String
    let blocked: String?
    let why: String
    let owner: String
    let asker: String
    let project: String?
    let options: [Option]
    let recommend: Recommendation?
    /// Kept as plain strings so that a marker this app does not know still asks for a second tap.
    let stakes: [String]?
    let evidence: [Evidence]?
    let askedAt: Date
    let due: Date?

    enum CodingKeys: String, CodingKey {
        case id, rev, status, title, blocked, why, owner, asker, project
        case options, recommend, stakes, evidence, due
        case askedAt = "asked_at"
    }

    var needsConfirmation: Bool { !(stakes ?? []).isEmpty }

    /// The options with the recommended one first; the others keep their order.
    var orderedOptions: [Option] {
        options.filter { isRecommended($0) } + options.filter { !isRecommended($0) }
    }

    func isRecommended(_ option: Option) -> Bool {
        option.key == recommend?.key
    }
}
