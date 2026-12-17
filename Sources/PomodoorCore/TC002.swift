import Foundation

/// Ulanzi TC002 on its own firmware: JSON over plain HTTP on the local network.
/// Notes: https://github.com/rogerchappel/pixel-sign-skill/blob/main/references/tc002.md
public enum TC002 {
    public struct Step: Equatable, Sendable {
        public let path: String
        public let body: Data
    }

    public struct Problem: LocalizedError {
        public let errorDescription: String?
        init(_ text: String) { errorDescription = text }
    }

    static let slot = "doorsign"

    /// The requests that put `content` up. Bringing it to the front is optional, because doing
    /// that every second would fight anyone turning the clock's dial.
    public static func steps(for content: Content, gif: Data?, bringToFront: Bool) throws -> [Step] {
        let body: [String: Any]
        switch content {
        case .clockFace:
            return [
                try step("/api/custom?name=\(slot)", [:]),
                try step("/switchApp", ["type": "tools", "index": 1]),
            ]
        case .sign(_, let name):
            guard let gif else { throw Problem("The \(name) sign is missing from the app.") }
            body = ["image": [["data": "data:image/gif;base64," + gif.base64EncodedString(),
                               "position": [0, 0]] as [String: Any]]]
        case .countdown(let text, let bar, let color):
            body = [
                "text": [["content": text, "fontHeight": 10, "align": "center", "valign": "middle",
                          "rect": [0, 0, 52, 11], "color": "#FFFFFF"] as [String: Any]],
                "draw": [["df": [0, 12, 52, 4, "#1A1A20"] as [Any]],
                         ["df": [0, 12, bar, 4, color] as [Any]]],
            ]
        }
        var steps = [try step("/api/custom?name=\(slot)", body)]
        if bringToFront { steps.append(try step("/api/switchDiyApp?name=\(slot)", [:])) }
        return steps
    }

    private static func step(_ path: String, _ body: [String: Any]) throws -> Step {
        Step(path: path, body: try JSONSerialization.data(withJSONObject: body))
    }

    /// Accepts an IP address or host name, with an optional port, and nothing else.
    public static func baseURL(_ address: String) -> URL? {
        let text = address.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty, text.range(of: "^[A-Za-z0-9.-]+(:[0-9]{1,5})?$", options: .regularExpression) != nil
        else { return nil }
        return URL(string: "http://" + text)
    }

    static func check(_ data: Data, _ response: URLResponse) throws {
        let http = (response as? HTTPURLResponse)?.statusCode ?? 0
        let reply = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        let code = reply?["code"] as? Int ?? http
        guard http == 200, code == 200 else {
            throw Problem(reply?["message"] as? String ?? "The clock answered with error \(http).")
        }
    }
}

/// Sends the newest content to the clock, one request at a time. If content changes while a
/// send is under way, only the latest is sent next.
public actor DisplaySender {
    private let session: URLSession
    private let report: @Sendable (String?) -> Void
    private var wanted: (content: Content, gif: Data?, address: String)?
    /// False when the display may be showing something else.
    private var inFront = false
    private var lastSign: String?
    private var busy = false
    private var newest = 0

    public init(report: @escaping @Sendable (String?) -> Void) {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 5
        config.connectionProxyDictionary = [:]
        session = URLSession(configuration: config)
        self.report = report
    }

    /// `order` must go up with each call, because separate tasks can arrive out of turn.
    public func show(_ content: Content, gif: Data?, address: String, order: Int) async {
        guard order > newest else { return }
        newest = order
        wanted = (content, gif, address)
        guard !busy else { return }
        busy = true
        while let next = wanted {
            wanted = nil
            do {
                try await send(next.content, next.gif, next.address)
                report(nil)
            } catch {
                inFront = false
                report(error.localizedDescription)
                try? await Task.sleep(for: .seconds(5))
                if wanted == nil { wanted = next }       // try again unless something newer came in
            }
        }
        busy = false
    }

    private func send(_ content: Content, _ gif: Data?, _ address: String) async throws {
        guard let base = TC002.baseURL(address) else { return }
        // Come forward for a new sign, but not for each tick or when taking turns with the countdown.
        var sign = lastSign
        if case .sign(let theme, let name) = content { sign = theme + "/" + name }
        let steps = try TC002.steps(for: content, gif: gif, bringToFront: !inFront || sign != lastSign)
        for (index, step) in steps.enumerated() {
            if index > 0 { try await Task.sleep(for: .milliseconds(400)) }   // the clock needs a moment
            guard let url = URL(string: base.absoluteString + step.path) else { return }
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = step.body
            let (data, response) = try await session.data(for: request)
            try TC002.check(data, response)
        }
        inFront = content != .clockFace
        lastSign = inFront ? sign : nil
    }
}
