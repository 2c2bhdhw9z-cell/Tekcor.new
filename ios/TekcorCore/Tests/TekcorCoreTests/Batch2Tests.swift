import XCTest
@testable import TekcorCore

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

private final class ProbeFake: HTTPTransport, @unchecked Sendable {
    var replies: [HTTPResponse]
    var paths: [String] = []
    init(_ replies: [HTTPResponse]) { self.replies = replies }
    func send(_ request: URLRequest) async throws -> HTTPResponse {
        paths.append(request.url?.path ?? "")
        if replies.isEmpty { return HTTPResponse(status: 500, headers: [:], body: Data()) }
        return replies.removeFirst()
    }
}

final class Batch2Tests: XCTestCase {
    func json(_ o: Any) -> Data { try! JSONSerialization.data(withJSONObject: o) }

    func testModelProbeReadsChatToolsVision() async {
        let conn = AIConnection.make(.openrouter)
        let model = ProviderModel(id: "openai/gpt-test", contextLength: 128_000)
        let chat = HTTPResponse(status: 200, headers: [:], body: json(["choices": [["message": ["content": "pong"]]]]))
        let tools = HTTPResponse(status: 200, headers: [:], body: json(["choices": [["message": ["tool_calls": [["id": "1", "function": ["name": "ping"]]]]]]]))
        let vision = HTTPResponse(status: 200, headers: [:], body: json(["choices": [["message": ["content": "pong"]]]]))
        let t = ProbeFake([chat, tools, vision])
        let r = await ModelProbe.run(connection: conn, key: "sk-test", model: model, transport: t)
        XCTAssertTrue(r.chat)
        XCTAssertTrue(r.tools)
        XCTAssertTrue(r.vision)
        XCTAssertEqual(r.context, 128_000)
        XCTAssertTrue(r.canBuild)
        XCTAssertTrue(r.summary.contains("tools work"))
        XCTAssertEqual(t.paths.count, 3)

        let failTools = HTTPResponse(status: 200, headers: [:], body: json(["choices": [["message": ["content": "I cannot call tools"]]]]))
        let t2 = ProbeFake([chat, failTools, vision])
        let r2 = await ModelProbe.run(connection: conn, key: "sk-test", model: model, transport: t2)
        XCTAssertFalse(r2.tools)
        XCTAssertFalse(r2.canBuild)
        XCTAssertTrue(r2.summary.contains("can plan, not build"))
    }

    func testWeeklyBackupDueAndRoundTrip() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = cal.date(from: DateComponents(year: 2026, month: 4, day: 1))!
        XCTAssertTrue(WeeklyBackup.isDue(last: nil, now: now))
        XCTAssertFalse(WeeklyBackup.isDue(last: now, now: now.addingTimeInterval(3 * 24 * 3600)))
        XCTAssertTrue(WeeklyBackup.isDue(last: now, now: now.addingTimeInterval(8 * 24 * 3600)))
        XCTAssertEqual(WeeklyBackup.filename(at: now, calendar: cal), "tekcor-backup-2026-04-01.tkb")
        let man = BackupManifest(at: now, projects: ["club"], canvasCount: 2, files: ["settings.json", "projects/club/canvas.json"])
        let packed = try WeeklyBackup.pack(manifest: man, files: [("settings.json", Data("{\"a\":1}".utf8))])
        let back = try WeeklyBackup.unpack(packed)
        XCTAssertEqual(back.manifest.projects, ["club"])
        XCTAssertEqual(String(data: back.files["settings.json"] ?? Data(), encoding: .utf8), "{\"a\":1}")
    }

    func testMCPOAuthDiscoveryResourceIssAndSSRF() throws {
        let resource = try MCPOAuth.canonicalResource("https://mcp.example.com/mcp/")
        XCTAssertEqual(resource, "https://mcp.example.com/mcp")
        XCTAssertThrowsError(try MCPOAuth.canonicalResource("https://127.0.0.1/mcp"))
        XCTAssertThrowsError(try MCPOAuth.canonicalResource("http://mcp.example.com/mcp"))
        let urls = MCPOAuth.protectedResourceURLs(for: resource)
        XCTAssertEqual(urls.first, "https://mcp.example.com/.well-known/oauth-protected-resource/mcp")
        XCTAssertEqual(MCPOAuth.parseWWWAuthenticate("Bearer realm=\"mcp\", resource_metadata=\"https://mcp.example.com/.well-known/oauth-protected-resource\""),
                       "https://mcp.example.com/.well-known/oauth-protected-resource")
        let prm = try MCPOAuth.parseResourceMetadata(resource: resource, data: json([
            "resource": resource,
            "authorization_servers": ["https://auth.example.com"],
            "scopes_supported": ["mcp"],
        ]))
        XCTAssertEqual(prm.authorizationServers, ["https://auth.example.com"])
        XCTAssertThrowsError(try MCPOAuth.parseResourceMetadata(resource: resource, data: json([
            "resource": "https://evil.example.com", "authorization_servers": ["https://auth.example.com"],
        ])))
        XCTAssertThrowsError(try MCPOAuth.parseResourceMetadata(resource: resource, data: json([
            "resource": resource, "authorization_servers": ["https://127.0.0.1"],
        ])))
        let asMeta = try MCPOAuth.parseServerMetadata(issuer: "https://auth.example.com", data: json([
            "issuer": "https://auth.example.com",
            "authorization_endpoint": "https://auth.example.com/authorize",
            "token_endpoint": "https://auth.example.com/token",
            "authorization_response_iss_parameter_supported": true,
            "client_id_metadata_document_supported": true,
        ]))
        XCTAssertTrue(asMeta.cimdSupported)
        XCTAssertTrue(asMeta.issParameterSupported)
        try MCPOAuth.checkIss(expected: "https://auth.example.com", iss: "https://auth.example.com", advertised: true)
        XCTAssertThrowsError(try MCPOAuth.checkIss(expected: "https://auth.example.com", iss: "https://evil.example.com", advertised: true))
        XCTAssertThrowsError(try MCPOAuth.checkIss(expected: "https://auth.example.com", iss: nil, advertised: true))
        let req = try MCPOAuth.authorizationRequest(resource: resource, server: asMeta, clientId: "tekcor", scopes: ["mcp"],
                                                    verifier: "abc", state: "st")
        let q = URLComponents(url: req.authorizationURL, resolvingAgainstBaseURL: false)!.queryItems!
        let val: (String) -> String? = { n in q.first { $0.name == n }?.value }
        XCTAssertEqual(val("resource"), resource)
        XCTAssertEqual(val("code_challenge_method"), "S256")
        XCTAssertEqual(val("state"), "st")
        XCTAssertEqual(val("redirect_uri"), MCPOAuth.redirectURI)
        XCTAssertTrue(MCPOAuth.tokenBody(code: "c", request: req).contains("resource="))
        XCTAssertTrue(MCPOAuth.refreshBody(refreshToken: "r", request: req).contains("grant_type=refresh_token"))
        let toks = try MCPOAuth.parseTokens(data: json(["access_token": "at", "refresh_token": "rt", "expires_in": 3600]), now: Date(timeIntervalSince1970: 0))
        XCTAssertEqual(toks.accessToken, "at")
        XCTAssertEqual(toks.refreshToken, "rt")
        XCTAssertEqual(toks.expiresAt, Date(timeIntervalSince1970: 3600))
        XCTAssertTrue(toks.isExpired(now: Date(timeIntervalSince1970: 4000)))
        XCTAssertFalse(toks.isExpired(now: Date(timeIntervalSince1970: 10)))
    }

    func testLiveSchemaSQL() {
        XCTAssertEqual(AppDataSQL.schema("club_scores", live: true), "app_club_scores_live")
        let live = AppDataSQL.setup(appId: "x", live: true)
        XCTAssertTrue(live.contains("create schema if not exists app_x_live"))
        XCTAssertTrue(live.contains("private.is_member_x_live()"))
        XCTAssertFalse(live.contains("app_x_test"))
        let test = AppDataSQL.setup(appId: "x")
        XCTAssertTrue(test.contains("private.is_member_x()"))
        XCTAssertTrue(test.contains("app_x_test"))
        XCTAssertTrue(AppDataSQL.apply(appId: "x", name: "m1", sql: "select 1", live: true).contains("app_x_live"))
        var cfg = AppDataConfig(appId: "x", schema: AppDataSQL.schema("x"), applied: ["m1"])
        XCTAssertFalse(cfg.liveCreated)
        cfg.liveCreated = true
        XCTAssertEqual(cfg.liveApplied, [])
    }
}
