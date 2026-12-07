import Foundation

/// A short list of ready-made remote tool servers the owner can connect in one tap (rule 66).
public struct MCPPreset: Equatable, Identifiable, Sendable {
    public var name: String
    public var url: String
    public var about: String
    public var id: String { url }
    public init(name: String, url: String, about: String) { self.name = name; self.url = url; self.about = about }

    public static let readyMade: [MCPPreset] = [
        .init(name: "Linear", url: "https://mcp.linear.app/mcp", about: "Issues, projects and cycles."),
        .init(name: "Notion", url: "https://mcp.notion.com/mcp", about: "Pages and databases."),
        .init(name: "GitHub", url: "https://api.githubcopilot.com/mcp/", about: "Issues, pull requests and the API."),
        .init(name: "Sentry", url: "https://mcp.sentry.dev/mcp", about: "Errors and performance."),
        .init(name: "Stripe", url: "https://mcp.stripe.com", about: "Payments and customers."),
        .init(name: "Atlassian", url: "https://mcp.atlassian.com/v1/sse", about: "Jira and Confluence."),
        .init(name: "PayPal", url: "https://mcp.paypal.com/mcp", about: "Payments and invoices."),
        .init(name: "Cloudflare", url: "https://bindings.mcp.cloudflare.com/mcp", about: "Workers, DNS and accounts."),
    ]
}
