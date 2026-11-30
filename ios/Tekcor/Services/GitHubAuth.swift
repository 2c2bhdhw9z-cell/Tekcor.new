import Foundation

/// A GitHub sign-in. For a GitHub App the token lasts 8 hours and comes with a refresh
/// token, which only the phone ever holds (rule 42).
struct GitHubToken: Codable, Hashable {
    var accessToken: String
    var refreshToken: String?
    var expiresAt: Date?
    var kind: String

    func needsRefresh(within seconds: TimeInterval = 3600) -> Bool {
        guard let expiresAt else { return false }
        return expiresAt.timeIntervalSinceNow < seconds
    }

    var minutesLeft: Int? {
        guard let expiresAt else { return nil }
        return max(0, Int(expiresAt.timeIntervalSinceNow / 60))
    }
}

/// The code the owner types into GitHub on the sign-in page (rule 42, rule 50).
struct DeviceCode {
    var deviceCode: String
    var userCode: String
    var verificationURL: String
    var interval: TimeInterval
    var requestedAt: Date
    var lifetime: TimeInterval

    var expiresAt: Date { requestedAt.addingTimeInterval(lifetime) }

    static let placeholder = DeviceCode(deviceCode: "", userCode: "", verificationURL: "https://github.com/login/device",
                                        interval: 5, requestedAt: Date(), lifetime: 900)
}

/// Sign-in with a GitHub App through the device flow: no client secret is needed, so the
/// client ID can live in a public repository and there is nothing to keep safe on the phone.
struct GitHubDeviceFlow {
    let clientID: String

    static let codeEndpoint = URL(string: "https://github.com/login/device/code")!
    static let tokenEndpoint = URL(string: "https://github.com/login/oauth/access_token")!
    static let verificationPage = URL(string: "https://github.com/login/device")!

    func requestCode() async throws -> DeviceCode {
        let (data, status) = try await post(Self.codeEndpoint, form: "client_id=\(escaped(clientID))")
        guard (200..<300).contains(status) else {
            throw FriendlyError("GitHub wouldn't start the sign-in. Check the client ID and try again.", detail: "\(status)")
        }
        let response: CodeResponse
        do {
            response = try JSONCoding.decoder.decode(CodeResponse.self, from: data)
        } catch {
            throw FriendlyError("GitHub's sign-in answer wasn't in a shape tekcor understands. Check the client ID and try again.",
                                detail: String(decoding: data, as: UTF8.self))
        }
        return DeviceCode(deviceCode: response.deviceCode,
                          userCode: response.userCode,
                          verificationURL: response.verificationURI,
                          interval: TimeInterval(max(1, response.interval)),
                          requestedAt: Date(),
                          lifetime: TimeInterval(max(60, response.expiresIn)))
    }

    /// Polls until the owner approves on the web page, the code expires, or it's denied.
    /// Follows GitHub's own poll interval and slows down when it asks (rule 42).
    func waitForToken(_ code: DeviceCode) async throws -> GitHubToken {
        var interval = max(1, code.interval)
        while true {
            if Date() >= code.expiresAt {
                throw FriendlyError("That code has expired. Tap Sign in again to get a new one.")
            }
            try await Task.sleep(for: .seconds(interval))

            let form = "client_id=\(escaped(clientID))"
                + "&device_code=\(escaped(code.deviceCode))"
                + "&grant_type=urn:ietf:params:oauth:grant-type:device_code"
            let (data, status) = try await post(Self.tokenEndpoint, form: form)
            guard (200..<300).contains(status) else {
                throw FriendlyError("GitHub didn't answer the sign-in. Try again in a minute.", detail: "\(status)")
            }

            let response: TokenResponse
            do {
                response = try JSONCoding.decoder.decode(TokenResponse.self, from: data)
            } catch {
                throw FriendlyError("GitHub's sign-in answer wasn't in a shape tekcor understands.",
                                    detail: String(decoding: data, as: UTF8.self))
            }

            if let accessToken = response.accessToken {
                return GitHubToken(accessToken: accessToken,
                                   refreshToken: response.refreshToken,
                                   expiresAt: response.expiresIn.map { Date().addingTimeInterval(TimeInterval($0)) },
                                   kind: "github-app")
            }

            switch response.error {
            case "authorization_pending", nil:
                continue
            case "slow_down":
                interval += 5
                continue
            case "expired_token":
                throw FriendlyError("That code has expired. Tap Sign in again to get a new one.")
            case "access_denied":
                throw FriendlyError("Sign-in was cancelled on GitHub.")
            case "device_flow_disabled":
                throw FriendlyError("Device sign-in is switched off for this GitHub App. Turn it on in the App's settings, then try again.")
            case "incorrect_client_credentials":
                throw FriendlyError("That client ID doesn't match the GitHub App. Check it and try again.")
            default:
                throw FriendlyError("GitHub couldn't finish the sign-in. Try again.", detail: response.error)
            }
        }
    }

    /// A GitHub App's sign-in lasts 8 hours. Only the phone renews it, so the phone and the
    /// build computer can never log each other out (rule 42).
    func refresh(_ token: GitHubToken) async throws -> GitHubToken {
        guard let refreshToken = token.refreshToken, !refreshToken.isEmpty else {
            throw FriendlyError("Your GitHub sign-in needs renewing. Sign in again.")
        }
        let form = "client_id=\(escaped(clientID))"
            + "&grant_type=refresh_token"
            + "&refresh_token=\(escaped(refreshToken))"
        let (data, status) = try await post(Self.tokenEndpoint, form: form)
        guard (200..<300).contains(status) else {
            throw FriendlyError("Your GitHub sign-in needs renewing. Sign in again.", detail: "\(status)")
        }
        let response: TokenResponse
        do {
            response = try JSONCoding.decoder.decode(TokenResponse.self, from: data)
        } catch {
            throw FriendlyError("Your GitHub sign-in needs renewing. Sign in again.",
                                detail: String(decoding: data, as: UTF8.self))
        }
        guard let accessToken = response.accessToken else {
            throw FriendlyError("Your GitHub sign-in needs renewing. Sign in again.", detail: response.error)
        }
        return GitHubToken(accessToken: accessToken,
                           refreshToken: response.refreshToken ?? refreshToken,
                           expiresAt: response.expiresIn.map { Date().addingTimeInterval(TimeInterval($0)) },
                           kind: token.kind)
    }

    // MARK: Poking the two endpoints

    private func post(_ url: URL, form: String) async throws -> (Data, Int) {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("tekcor", forHTTPHeaderField: "User-Agent")
        request.httpBody = Data(form.utf8)
        let (data, response) = try await URLSession.shared.data(for: request)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }

    private func escaped(_ value: String) -> String {
        value.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? value
    }

    // MARK: What GitHub sends back

    private struct CodeResponse: Decodable {
        let deviceCode: String
        let userCode: String
        let verificationURI: String
        let expiresIn: Int
        let interval: Int

        enum CodingKeys: String, CodingKey {
            case deviceCode = "device_code"
            case userCode = "user_code"
            case verificationURI = "verification_uri"
            case expiresIn = "expires_in"
            case interval
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            deviceCode = try container.decode(String.self, forKey: .deviceCode)
            userCode = try container.decode(String.self, forKey: .userCode)
            verificationURI = try container.decodeIfPresent(String.self, forKey: .verificationURI)
                ?? "https://github.com/login/device"
            expiresIn = try container.decodeIfPresent(Int.self, forKey: .expiresIn) ?? 900
            interval = try container.decodeIfPresent(Int.self, forKey: .interval) ?? 5
        }
    }

    private struct TokenResponse: Decodable {
        let accessToken: String?
        let refreshToken: String?
        let expiresIn: Int?
        let error: String?

        enum CodingKeys: String, CodingKey {
            case accessToken = "access_token"
            case refreshToken = "refresh_token"
            case expiresIn = "expires_in"
            case error
        }
    }
}
