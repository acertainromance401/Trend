import SwiftUI
import GoogleMobileAds
import AppTrackingTransparency

@main
struct TrendApp: App {
    @StateObject private var store = KeywordStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .task {
                    MobileAds.shared.start(completionHandler: nil)
                    if #available(iOS 14, *) {
                        ATTrackingManager.requestTrackingAuthorization(completionHandler: { _ in })
                    }
                }
        }
    }
}
