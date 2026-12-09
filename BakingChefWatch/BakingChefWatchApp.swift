import Observation
import SwiftUI
import WatchConnectivity

@main
struct BakingChefWatchApp: App {
    @State private var model = WatchModel.shared

    var body: some Scene {
        WindowGroup {
            WatchRootView().environment(model)
        }
    }
}

/// Watch state: mirrors the running bakes of the iPhone and sends actions back.
@MainActor
@Observable
final class WatchModel {
    static let shared = WatchModel()
    private(set) var sessions: [BakeSession] = []
    @ObservationIgnored private let connector = WatchConnector()

    private init() { connector.activate() }

    func receive(_ sessions: [BakeSession]) { self.sessions = sessions }

    func session(id: UUID) -> BakeSession? { sessions.first { $0.id == id } }

    func send(_ action: SessionAction, to id: UUID) {
        guard let i = sessions.firstIndex(where: { $0.id == id }) else { return }
        sessions[i].apply(action)          // update immediately, the iPhone confirms afterwards
        connector.send(action, sessionID: id)
    }
}

final class WatchConnector: NSObject, WCSessionDelegate {
    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func send(_ action: SessionAction, sessionID: UUID) {
        guard let message = SyncCodec.message(action, sessionID: sessionID) else { return }
        let wc = WCSession.default
        if wc.isReachable {
            wc.sendMessage(message, replyHandler: nil) { _ in wc.transferUserInfo(message) }
        } else {
            wc.transferUserInfo(message)   // delivered as soon as the iPhone is reachable
        }
    }

    private func deliver(_ context: [String: Any]) {
        guard let data = context[SyncKeys.sessions] as? Data else { return }
        let sessions = SyncCodec.decodeSessions(data)
        Task { @MainActor in WatchModel.shared.receive(sessions) }
    }

    func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        deliver(session.receivedApplicationContext)
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        deliver(applicationContext)
    }
}
