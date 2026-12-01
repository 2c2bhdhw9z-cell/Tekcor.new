import XCTest
@testable import TekcorCore

final class ThinkingTests: XCTestCase {
    let catalog = ["claude-sonnet-5", "claude-sonnet-5-thinking", "claude-opus-4-8", "gpt-5.6-terra", "gpt-5", "gemini-4-neon"]

    func testOpenAIGetsEffortLevelsWithMaxOnlyWhereSupported() {
        XCTAssertEqual(Thinking.choices(for: "gpt-5.6-terra", catalog: catalog).map(\.label), ["Low", "Medium", "High", "Max"])
        XCTAssertEqual(Thinking.choices(for: "gpt-5.6-terra", catalog: catalog).last?.effort, "xhigh")
        XCTAssertEqual(Thinking.choices(for: "gpt-5", catalog: catalog).map(\.label), ["Low", "Medium", "High"])
        XCTAssertTrue(Thinking.choices(for: "gpt-5", catalog: catalog).allSatisfy { $0.modelId == "gpt-5" })
    }

    func testClaudeSwitchesToTheThinkingModelAndSendsNoEffort() {
        let c = Thinking.choices(for: "claude-sonnet-5", catalog: catalog)
        XCTAssertEqual(c.map(\.label), ["Standard", "Thinking"])
        XCTAssertEqual(c.map(\.modelId), ["claude-sonnet-5", "claude-sonnet-5-thinking"])
        XCTAssertTrue(c.allSatisfy { $0.effort == nil })
        XCTAssertEqual(Thinking.choices(for: "claude-sonnet-5-thinking", catalog: catalog), c)
    }

    func testModelsWithoutASwitchShowNothing() {
        XCTAssertTrue(Thinking.choices(for: "claude-opus-4-8", catalog: catalog).isEmpty)
        XCTAssertTrue(Thinking.choices(for: "gemini-4-neon", catalog: catalog).isEmpty)
        XCTAssertNil(Thinking.resolve(model: "gemini-4-neon", catalog: catalog, remembered: "High"))
    }

    func testResolveRemembersAndFallsBack() {
        XCTAssertEqual(Thinking.resolve(model: "gpt-5", catalog: catalog, remembered: "High")?.effort, "high")
        XCTAssertEqual(Thinking.resolve(model: "gpt-5", catalog: catalog, remembered: "Max")?.effort, "medium")
        XCTAssertEqual(Thinking.resolve(model: "gpt-5", catalog: catalog, remembered: nil)?.effort, "medium")
        XCTAssertEqual(Thinking.resolve(model: "claude-sonnet-5-thinking", catalog: catalog, remembered: nil)?.label, "Thinking")
        XCTAssertEqual(Thinking.resolve(model: "claude-sonnet-5", catalog: catalog, remembered: "Thinking")?.modelId, "claude-sonnet-5-thinking")
    }

    func testThinkingTwinsAreHiddenFromTheList() {
        XCTAssertEqual(Thinking.listed(catalog), ["claude-sonnet-5", "claude-opus-4-8", "gpt-5.6-terra", "gpt-5", "gemini-4-neon"])
        XCTAssertEqual(Thinking.listed(["claude-haiku-4-5-thinking"]), ["claude-haiku-4-5-thinking"])
    }
}
