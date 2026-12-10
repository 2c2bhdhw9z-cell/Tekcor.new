import Testing
@testable import TekcorCore

@Suite struct RunOutcomeTests {
    @Test func cloneOrAnswerIsNotANewVersion() {
        #expect(!RunOutcome.madeNewVersion(commitSha: "abc1234", tools: ["list_repos", "clone_repo"]))
        #expect(!RunOutcome.madeNewVersion(commitSha: "abc1234", tools: ["read_file", "list_files"]))
        #expect(!RunOutcome.madeNewVersion(commitSha: nil, tools: ["write_file"]))
    }

    @Test func aBuildThatChangedTheAppIsANewVersion() {
        #expect(RunOutcome.madeNewVersion(commitSha: "abc1234", tools: ["read_file", "write_file"]))
        #expect(RunOutcome.madeNewVersion(commitSha: "abc1234", tools: ["clone_repo", "write_file"]))
        #expect(RunOutcome.madeNewVersion(commitSha: "abc1234", tools: []))
    }

    @Test func plainStepLabels() {
        #expect(RunOutcome.stepLabel(tool: "list_repos", ok: true) == "Listed your repos")
        #expect(RunOutcome.stepLabel(tool: "clone_repo", ok: true, detail: "Copied 2c2bhdhw9z-cell/Continuum- into Continuum-/ (40 files and folders).") == "Cloned Continuum-")
        #expect(!RunOutcome.stepLabel(tool: "clone_repo", ok: true).contains("✓"))
    }
}
