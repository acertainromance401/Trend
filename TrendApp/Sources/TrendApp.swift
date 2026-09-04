import SwiftUI
import GoogleMobileAds
import AppTrackingTransparency

@main
struct TrendApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store = KeywordStore()
    @State private var hasConfiguredAds = false
    @State private var canLoadAds = false

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environment(\.canLoadAds, canLoadAds)
                .onChange(of: scenePhase, initial: true) { _, newPhase in
                    guard newPhase == .active, !KeywordStore.isScreenshotMode else { return }
                    configureAdsIfNeeded()
                }
        }
    }

    private func configureAdsIfNeeded() {
        guard !hasConfiguredAds else { return }
        hasConfiguredAds = true

        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else {
            startAds()
            return
        }

        ATTrackingManager.requestTrackingAuthorization { _ in
            Task { @MainActor in
                startAds()
            }
        }
    }

    private func startAds() {
        MobileAds.shared.start(completionHandler: nil)
        canLoadAds = true
    }
}

private struct CanLoadAdsKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var canLoadAds: Bool {
        get { self[CanLoadAdsKey.self] }
        set { self[CanLoadAdsKey.self] = newValue }
    }
}
