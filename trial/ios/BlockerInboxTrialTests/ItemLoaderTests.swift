import XCTest
@testable import BlockerInboxTrial

/// The tests run inside the app, so `Bundle.main` is the app bundle that holds `item.json`.
final class ItemLoaderTests: XCTestCase {
    func testLoadsBundledExample() throws {
        let item = try ItemLoader.load()

        XCTAssertEqual(item.id, "infra-agent-20261012-db-migration")
        XCTAssertEqual(item.status, .open)
        XCTAssertEqual(item.title, "Run the production database migration tonight?")
        XCTAssertEqual(item.options.map(\.key), ["A", "B", "C"])
        XCTAssertEqual(item.recommend?.key, "A")
        XCTAssertTrue(item.needsConfirmation)
        // 2026-10-12T05:00:00+09:00 and 2026-10-14T23:00:00+09:00
        XCTAssertEqual(item.askedAt, Date(timeIntervalSince1970: 1_791_748_800))
        XCTAssertEqual(item.due, Date(timeIntervalSince1970: 1_791_986_400))
    }

    func testMissingFileThrowsFileNotFound() {
        XCTAssertThrowsError(try ItemLoader.load(named: "no-such-item")) { error in
            XCTAssertEqual(error as? ItemLoaderError, .fileNotFound("no-such-item.json"))
        }
    }

    func testMissingRequiredFieldThrowsDecodingError() {
        let json = Data(#"{"v": 1, "id": "a", "rev": 1, "status": "open"}"#.utf8)

        XCTAssertThrowsError(try ItemLoader.decode(json)) { error in
            guard case DecodingError.keyNotFound(let key, _) = error else {
                return XCTFail("Unexpected error: \(error)")
            }
            XCTAssertEqual(key.stringValue, "title")
        }
    }
}
