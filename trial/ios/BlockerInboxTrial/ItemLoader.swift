import Foundation

enum ItemLoaderError: Error, Equatable {
    case fileNotFound(String)
}

enum ItemLoader {
    /// Loads an item from a JSON file in the bundle. The app bundles `examples/item.json`.
    static func load(named name: String = "item", from bundle: Bundle = .main) throws -> BlockerItem {
        guard let url = bundle.url(forResource: name, withExtension: "json") else {
            throw ItemLoaderError.fileNotFound("\(name).json")
        }
        return try decode(Data(contentsOf: url))
    }

    static func decode(_ data: Data) throws -> BlockerItem {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            guard let date = parseDate(text) else {
                throw DecodingError.dataCorruptedError(
                    in: container,
                    debugDescription: "Not an ISO 8601 date-time: \(text)"
                )
            }
            return date
        }
        return try decoder.decode(BlockerItem.self, from: data)
    }

    /// The schema allows date-times with and without fractional seconds.
    /// ISO8601DateFormatter accepts only the form it is set up for, so try both.
    private static func parseDate(_ text: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        if let date = formatter.date(from: text) {
            return date
        }
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: text)
    }
}
