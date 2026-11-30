import XCTest
import TekcorCore  // deliberately not @testable: proves the app can use these from outside the package

final class PublicAPITests: XCTestCase {
    func testAppFacingInitializers() {
        _ = GitHubUser(login: "me", id: 1, name: "Me", avatarUrl: nil)
        _ = GitHubToken(accessToken: "x", kind: "app")
        _ = Project(slug: "a", name: "A", repo: "tekcor-p-a", pinned: true, updatedAt: Date(), mode: .quick)
        _ = Milestone(position: 0, title: "t", description: "d", glyphWords: "g", iconName: "trophy", status: .done,
                      doneBy: .system, threadId: "t", mockupBrief: "b", commitShas: ["x"])
        _ = ChatMessage(threadId: "t", parentId: nil, role: .owner, provenance: .owner, text: "hi")
        _ = Roadmap(milestones: [])
        _ = ProjectsIndex(projects: [])
        var s = Settings()
        s.monthlyCapUsd = 1
        _ = FriendlyError("x", action: "y")
        _ = RGB(r: 1, g: 0, b: 0).mixed(with: .white, amount: 0.5)
        _ = ModelCatalog(baseURL: "https://x", key: "k")
        _ = E2BAPI(apiKey: "k")
        _ = GitHubDeviceFlow(clientId: "c")
        _ = TekcorDataRepo(api: GitHubAPI(token: "t"), owner: "me")
        _ = Spending.capState(spent: 1, cap: 2)
        _ = Accent.textColor(on: .black)
        XCTAssertTrue(true)
    }
}

final class ClientIDTests: XCTestCase {
    func testClientIdValidation() {
        XCTAssertEqual(try? GitHubClientID.validate("  Iv23liAbC123 \n").get(), "Iv23liAbC123")
        if case .failure(let e) = GitHubClientID.validate("SHA256:abc+def=") { XCTAssertEqual(e.message, GitHubClientID.fingerprintMessage) } else { XCTFail() }
        if case .success = GitHubClientID.validate("Ov23abc") { XCTFail() }
        if case .success = GitHubClientID.validate("") { XCTFail() }
    }
}
