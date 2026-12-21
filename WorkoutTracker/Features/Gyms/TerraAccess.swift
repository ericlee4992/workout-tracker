import Foundation
import SwiftUI

/// The account session an AI request was sent with, and whether it is still the current one: a reply or a refusal
/// for an ended or replaced session changes nothing, and a refusal signs out only the session it refused
/// (codex-review-06-app F2, B1, B2). Checked synchronously where the result lands, not only by a view's `onChange`.
struct AISessionBinding {
    let token: String?
    let isCurrent: @MainActor () -> Bool

    @MainActor static func bind(_ account: AccountStore) -> AISessionBinding {
        let token = account.token
        return AISessionBinding(token: token, isCurrent: { [weak account] in account?.token == token })
    }

    /// No account involved (tests of the model alone).
    static let unbound = AISessionBinding(token: nil, isCurrent: { true })
}

/// Consent is local to this installation and can be revoked in Settings.
/// Permission to send a photograph does not authorize sending a routine profile.
enum TerraAccess {
    static let photoConsentKey = "openai.photoConsent.v1"
    static let routineConsentKey = "openai.routineConsent.v1"
    /// Machine updates 06 (D104): agreeing that the gym's machine list goes with a scan, on top of the photo's consent —
    /// its own key, so people who agreed to the photo before see the new fact once (and Ask AI's setup is not re-asked).
    static let machineListConsentKey = "openai.machineListConsent.v1"
    static var fixture: Bool { WorkoutTrackerStore.fixtureIsEnabled("-uiTestTerra") }
    static var bypassesConsent: Bool { fixture && !ProcessInfo.processInfo.arguments.contains("-uiTestTerraNeedsConsent") }

    /// Ticket 06: AI needs a signed-in account (D60). The UI-test fixture answers locally, signed out too — unless a
    /// sample account is in play (`ProfileSample`), which then decides, so the signed-out screens can be driven.
    @MainActor static func ready(_ account: AccountStore) -> Bool {
        account.isSignedIn || (fixture && !account.isAvailable)
    }

    /// The server client for this session; nil signed out. A 401 signs the phone out (only if that session is still the
    /// current one), so every AI entry point then shows Sign In.
    @MainActor static func client(_ account: AccountStore) -> AIServerClient? {
        guard let baseURL = account.client?.baseURL, let token = account.token else { return nil }
        return AIServerClient(baseURL: baseURL, token: token, onUnauthorized: { [weak account] refused in
            Task { @MainActor in account?.invalidate(token: refused) }
        })
    }

    static func fixtureDelay() async throws {
        let arguments = ProcessInfo.processInfo.arguments
        try await Task.sleep(for: .milliseconds(arguments.contains("-uiTestTerraSlow") ? 4000 : 200))
        if let failure = fixtureFailure { throw failure }
    }

    nonisolated(unsafe) private static var expiredOnceServed = false

    /// The fixture's failures, one flag each, for the captures and the error-copy tests.
    static var fixtureFailure: AIServerError? {
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-uiTestTerraOffline") { return .offline }
        if arguments.contains("-uiTestTerraExpired") { return .signedOut }
        // The first request only: the session is refused, then (after signing in again) the fixture answers.
        if arguments.contains("-uiTestTerraExpiredOnce"), !expiredOnceServed { expiredOnceServed = true; return .signedOut }
        if arguments.contains("-uiTestTerraPaused") { return .paused }
        if arguments.contains("-uiTestTerraLimit") { return .limit(.scanMachine, 60, resetsAt: AIResetCopy.nextReset()) }
        if arguments.contains("-uiTestTerraRoutineLimit") { return .limit(.routineWeek, 10, resetsAt: AIResetCopy.nextReset()) }
        return nil
    }
}
