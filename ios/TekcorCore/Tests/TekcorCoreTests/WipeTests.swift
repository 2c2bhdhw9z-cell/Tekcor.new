import XCTest
@testable import TekcorCore

final class WipeTests: XCTestCase {
    func testOnlyTekcorsOwnThingsAreListed() {
        let ps = [Project(slug: "club", name: "Club", repo: "tekcor-p-club"), Project(slug: "side", name: "Side", repo: TekcorDataRepo.name)]
        let p = WipePlan.make(login: "Brett", projects: ps, siteDescription: "Apps made with tekcor",
                              secretNames: ["tekcor_github_basic", "stripe_live", "tekcor_ai_openrouter"], supabaseRef: "abc")
        XCTAssertEqual(p.repos, [TekcorDataRepo.name, "tekcor-p-club"])
        XCTAssertEqual(p.siteRepo, "brett.github.io")
        XCTAssertEqual(p.secrets, ["tekcor_ai_openrouter", "tekcor_github_basic"])
        XCTAssertEqual(p.lines.count, 5)
        XCTAssertTrue(p.lines[0].hasPrefix("3 GitHub repositories"))
        // A github.io site tekcor didn't make is never touched.
        XCTAssertNil(WipePlan.make(login: "b", projects: [], siteDescription: "My blog", secretNames: [], supabaseRef: nil).siteRepo)
    }

    func testTypedConfirmation() {
        XCTAssertTrue(WipePlan.confirmed(" DELETE "))
        XCTAssertFalse(WipePlan.confirmed("delete"))
        var o = WipeOutcome(); o.done = ["a"]
        XCTAssertEqual(o.summary, "Everything is deleted.")
        o.left = [.init(what: "b", why: "x", link: nil)]
        XCTAssertTrue(o.summary.hasPrefix("Deleted 1 of 2"))
    }
}
