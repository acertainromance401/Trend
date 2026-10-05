import SwiftUI

@main
struct TrendApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store = KeywordStore()
    @StateObject private var adConsent = AdConsentManager(
        service: GoogleAdConsentService(),
        isEnabled: !KeywordStore.isScreenshotMode
            && ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil
    )

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environment(\.canLoadAds, adConsent.canLoadAds)
                .environment(\.adConsent, adConsent)
                .environment(\.adConsentRevision, adConsent.adRevision)
                .task { await adConsent.activate() }
                .onChange(of: scenePhase, initial: true) { _, newPhase in
                    guard newPhase == .active else { return }
                    Task { await adConsent.activate() }
                }
        }
    }
}

private struct CanLoadAdsKey: EnvironmentKey {
    static let defaultValue = false
}

private struct AdConsentKey: EnvironmentKey {
    static let defaultValue: AdConsentManager? = nil
}

private struct AdConsentRevisionKey: EnvironmentKey {
    static let defaultValue = 0
}

extension EnvironmentValues {
    var canLoadAds: Bool {
        get { self[CanLoadAdsKey.self] }
        set { self[CanLoadAdsKey.self] = newValue }
    }

    var adConsent: AdConsentManager? {
        get { self[AdConsentKey.self] }
        set { self[AdConsentKey.self] = newValue }
    }

    var adConsentRevision: Int {
        get { self[AdConsentRevisionKey.self] }
        set { self[AdConsentRevisionKey.self] = newValue }
    }
}
