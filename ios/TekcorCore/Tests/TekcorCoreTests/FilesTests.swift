import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import XCTest
@testable import TekcorCore

final class FakeContents: HTTPTransport, @unchecked Sendable {
    var seen: [String] = []
    let lock = NSLock()
    func send(_ request: URLRequest) async throws -> HTTPResponse {
        lock.lock(); defer { lock.unlock() }
        seen.append(request.url!.absoluteString)
        let path = request.url!.path
        if path.hasSuffix("/contents/missing") { return HTTPResponse(status: 404, headers: [:], body: Data("{}".utf8)) }
        let items: [[String: Any]] = [
            ["name": "package.json", "path": "package.json", "type": "file", "size": 120],
            ["name": "src", "path": "src", "type": "dir"],
            ["name": "README.md", "path": "README.md", "type": "file", "size": 40],
            ["name": "assets", "path": "assets", "type": "dir"],
        ]
        return HTTPResponse(status: 200, headers: [:], body: try JSONSerialization.data(withJSONObject: items))
    }
}

final class FilesTests: XCTestCase {
    func testListDirectorySortsFoldersFirstAndPassesRef() async throws {
        let fake = FakeContents()
        let api = GitHubAPI(token: "t", transport: fake)
        let list = try await api.listDirectory(owner: "me", repo: "tekcor-data", path: "/", ref: "project/scores")
        XCTAssertEqual(list.map(\.name), ["assets", "src", "package.json", "README.md"])
        XCTAssertTrue(list[0].isFolder)
        XCTAssertTrue(fake.seen[0].hasSuffix("/repos/me/tekcor-data/contents?ref=project/scores"), fake.seen[0])
    }

    func testListDirectoryMissingIsEmpty() async throws {
        let api = GitHubAPI(token: "t", transport: FakeContents())
        let list = try await api.listDirectory(owner: "me", repo: "r", path: "missing")
        XCTAssertEqual(list, [])
    }
}
