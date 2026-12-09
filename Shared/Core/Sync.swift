import Foundation

/// Keys used for iPhone ⇄ Watch messages (WatchConnectivity).
enum SyncKeys {
    /// All running bakes (application context iPhone → Watch).
    static let sessions = "sessions"
    static let action = "action"
    static let sessionID = "sessionID"
    /// Step index in the userInfo of a "step is due" notification.
    static let step = "step"
    static let timestamp = "ts"
}

enum SyncCodec {
    static func encode(_ sessions: [BakeSession]) -> Data {
        (try? JSONEncoder().encode(sessions)) ?? Data()
    }

    static func decodeSessions(_ data: Data) -> [BakeSession] {
        (try? JSONDecoder().decode([BakeSession].self, from: data)) ?? []
    }

    static func message(_ action: SessionAction, sessionID: UUID) -> [String: Any]? {
        guard let data = try? JSONEncoder().encode(action) else { return nil }
        return [SyncKeys.action: data, SyncKeys.sessionID: sessionID.uuidString]
    }

    static func decodeMessage(_ message: [String: Any]) -> (UUID, SessionAction)? {
        guard let data = message[SyncKeys.action] as? Data,
              let idString = message[SyncKeys.sessionID] as? String,
              let id = UUID(uuidString: idString),
              let action = try? JSONDecoder().decode(SessionAction.self, from: data) else { return nil }
        return (id, action)
    }
}
