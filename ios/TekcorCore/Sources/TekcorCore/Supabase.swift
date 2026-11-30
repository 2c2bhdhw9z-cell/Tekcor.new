import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Per-project app data settings (rules 17-20), in tekcor-data/projects/<slug>/supabase.json.
public struct AppDataConfig: Codable, Equatable, Sendable {
    public var appId: String?
    public var schema: String?
    public var applied: [String] = []
    public init(appId: String? = nil, schema: String? = nil, applied: [String] = []) { self.appId = appId; self.schema = schema; self.applied = applied }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        appId = try? c.decodeIfPresent(String.self, forKey: .appId)
        schema = try? c.decodeIfPresent(String.self, forKey: .schema)
        applied = (try? c.decode([String].self, forKey: .applied)) ?? []
    }
    enum CodingKeys: String, CodingKey { case appId, schema, applied }
}

public struct SupabaseProject: Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var region: String?
    public var status: String?
    public var organizationId: String?

    public init(id: String, name: String, region: String? = nil, status: String? = nil, organizationId: String? = nil) {
        self.id = id; self.name = name; self.region = region; self.status = status; self.organizationId = organizationId
    }
}

public struct SupabaseOrg: Codable, Equatable, Sendable { public var id: String; public var name: String }

/// The Supabase Management API, used ONLY from the phone with the owner's access token (rule 17).
public struct SupabaseAPI: Sendable {
    public var token: String
    public var transport: HTTPTransport
    public var base = "https://api.supabase.com"
    public static let projectName = "tekcor-apps"
    public static let region = "us-east-2"

    public init(token: String, transport: HTTPTransport = URLSessionTransport()) { self.token = token; self.transport = transport }

    func call(_ method: String, _ path: String, body: Any? = nil) async throws -> HTTPResponse {
        var req = URLRequest(url: URL(string: base + path)!)
        req.httpMethod = method
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let r = try await transport.send(req)
        if r.status == 401 { throw FriendlyError("Supabase says your access token isn't valid.", action: "Check the token in Settings", detail: r.text) }
        return r
    }

    static func decode<T: Decodable>(_ t: T.Type, _ r: HTTPResponse, _ what: String) throws -> T {
        guard r.ok, let v = try? JSONCoding.decoder.decode(T.self, from: r.body) else {
            throw FriendlyError("Supabase couldn't \(what).", detail: "HTTP \(r.status): \(r.text.prefix(300))")
        }
        return v
    }

    public func organizations() async throws -> [SupabaseOrg] { try Self.decode([SupabaseOrg].self, try await call("GET", "/v1/organizations"), "list your organizations") }
    public func projects() async throws -> [SupabaseProject] { try Self.decode([SupabaseProject].self, try await call("GET", "/v1/projects"), "list your projects") }

    public func findTekcorApps() async throws -> SupabaseProject? { try await projects().first { $0.name == Self.projectName } }

    public func createTekcorApps(organizationId: String, dbPassword: String) async throws -> SupabaseProject {
        let r = try await call("POST", "/v1/projects", body: ["name": Self.projectName, "organization_id": organizationId, "region": Self.region, "db_pass": dbPassword])
        return try Self.decode(SupabaseProject.self, r, "create tekcor-apps")
    }

    /// "Wake tekcor-apps": free projects pause after a week without use (rule 47).
    public func restore(ref: String) async throws {
        let r = try await call("POST", "/v1/projects/\(ref)/restore")
        guard r.ok else { throw FriendlyError("Supabase couldn't wake tekcor-apps.", detail: r.text) }
    }

    @discardableResult
    public func query(ref: String, _ sql: String) async throws -> HTTPResponse {
        let r = try await call("POST", "/v1/projects/\(ref)/database/query", body: ["query": sql])
        guard r.ok else { throw FriendlyError("The database refused that change.", action: "See details", detail: r.text) }
        return r
    }

    public func exposeSchemas(ref: String, _ schemas: [String]) async throws {
        let r = try await call("PATCH", "/v1/projects/\(ref)/postgrest", body: ["db_schema": (["public", "graphql_public"] + schemas).joined(separator: ",")])
        guard r.ok else { throw FriendlyError("Supabase couldn't share the app's data.", detail: r.text) }
    }

    public func publishableKey(ref: String) async throws -> String? {
        struct K: Decodable { var name: String?; var apiKey: String?; var type: String? }
        let keys = try Self.decode([K].self, try await call("GET", "/v1/projects/\(ref)/api-keys?reveal=false"), "read the app keys")
        return (keys.first { $0.type == "publishable" } ?? keys.first { $0.name == "anon" })?.apiKey
    }
}

/// SQL tekcor runs itself (never the AI): the per-app schema, its login role, members and is_member() (rules 17, 47).
public enum AppDataSQL {
    public static func appId(for slug: String) -> String {
        String(slug.lowercased().map { $0.isLetter || $0.isNumber ? $0 : "_" }).prefix(30).description
    }

    public static func schema(_ appId: String, live: Bool = false) -> String { "app_\(appId)_\(live ? "live" : "test")" }

    public static func setup(appId: String) -> String {
        let s = schema(appId)
        return """
        create schema if not exists private;
        create schema if not exists \(s);
        do $$ begin
          if not exists (select 1 from pg_roles where rolname = '\(s)_owner') then
            create role \(s)_owner nologin;
          end if;
        end $$;
        alter schema \(s) owner to \(s)_owner;
        create table if not exists \(s).members (user_id uuid primary key references auth.users on delete cascade, added_at timestamptz not null default now());
        alter table \(s).members enable row level security;
        create or replace function private.is_member_\(appId)() returns boolean language sql stable set search_path = '' as $$
          select exists (select 1 from \(s).members m where m.user_id = (select auth.uid()));
        $$;
        drop policy if exists "members see themselves" on \(s).members;
        create policy "members see themselves" on \(s).members for select to authenticated using (user_id = (select auth.uid()));
        grant usage on schema \(s) to authenticated, anon;
        grant usage on schema private to authenticated;
        grant execute on function private.is_member_\(appId)() to authenticated;
        create table if not exists \(s)._tekcor_migrations (name text primary key, applied_at timestamptz not null default now());
        revoke all on \(s)._tekcor_migrations from anon, authenticated;
        """
    }

    /// Run one migration and record it, in one transaction so a failure rolls back (rule 19).
    public static func apply(appId: String, name: String, sql: String) -> String {
        let s = schema(appId)
        let safeName = name.replacingOccurrences(of: "'", with: "''")
        return "begin;\nset local search_path = \(s);\n\(sql)\ninsert into \(s)._tekcor_migrations(name) values ('\(safeName)');\ncommit;"
    }

    /// The member / non-member / anonymous check (rule 19): every table with data has RLS on.
    public static func rlsCheck(appId: String) -> String {
        let s = schema(appId)
        return "select c.relname as table_name, c.relrowsecurity as rls from pg_class c join pg_namespace n on n.oid = c.relnamespace where n.nspname = '\(s)' and c.relkind = 'r' and c.relname <> '_tekcor_migrations';"
    }

    /// The member / non-member / anonymous check reads rows as each role and must see only what it may.
    public static func roleProbe(appId: String, table: String, role: String) -> String {
        let s = schema(appId)
        return "begin; set local role \(role); select count(*) from \(s).\(table); rollback;"
    }

    public static func isDestructive(_ sql: String) -> Bool {
        let s = sql.replacingOccurrences(of: #"--[^\n]*"#, with: "", options: .regularExpression)
        let patterns = [#"\bdrop\s+(table|schema|column|view|function|policy|type|index|role)\b"#, #"\btruncate\b"#,
                        #"\balter\s+table\b[^;]*\bdrop\b"#, #"\bdelete\s+from\b(?![^;]*\bwhere\b)"#]
        return patterns.contains { s.range(of: $0, options: [.regularExpression, .caseInsensitive]) != nil }
    }

    /// Plain-English data layout for the Plan tab (step 6).
    public static func layout(_ files: [String]) -> [(table: String, columns: [String])] {
        var order: [String] = []
        var tables: [String: [String]] = [:]
        let create = try! NSRegularExpression(pattern: #"create\s+table\s+(?:if\s+not\s+exists\s+)?(?:[a-z0-9_]+\.)?"?([a-z0-9_]+)"?\s*\(([\s\S]*?)\);"#, options: [.caseInsensitive])
        for sql in files {
            let ns = sql as NSString
            for m in create.matches(in: sql, range: NSRange(location: 0, length: ns.length)) {
                let name = ns.substring(with: m.range(at: 1))
                let body = ns.substring(with: m.range(at: 2))
                let cols = body.components(separatedBy: ",").compactMap { part -> String? in
                    let w = part.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: " ").first.map(String.init)?.replacingOccurrences(of: "\"", with: "")
                    guard let w, !w.isEmpty, !["primary", "foreign", "unique", "constraint", "check"].contains(w.lowercased()), !w.contains("(") , !w.contains(")") else { return nil }
                    return w
                }
                if tables[name] == nil { order.append(name) }
                tables[name] = cols
            }
        }
        return order.compactMap { t in tables[t].map { (t, $0) } }
    }
}
