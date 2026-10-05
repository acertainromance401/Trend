import SwiftUI
import GoogleMobileAds
import UserMessagingPlatform

/// 실제 콘텐츠 너비를 측정하며, 읽을 내용을 가리지 않도록 랭킹 목록 아래에 배치한다.
struct AdaptiveBannerView: View {
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var width: CGFloat = 0

    private var adSize: AdSize? {
        guard width >= 320 else { return nil }
        return verticalSizeClass == .compact
            ? largeLandscapeAnchoredAdaptiveBanner(width: width)
            : largePortraitAnchoredAdaptiveBanner(width: width)
    }

    var body: some View {
        let height = adSize.map { cgSize(for: $0).height } ?? 0
        GeometryReader { _ in
            if let adSize {
                BannerAdView(adSize: adSize)
                    .frame(width: width, height: height)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(height: height)
        .onGeometryChange(for: CGFloat.self) { geometry in
            floor(min(geometry.size.width, 680))
        } action: { width = $0 }
    }
}

struct BannerAdView: UIViewRepresentable {
    @Environment(\.canLoadAds) private var canLoadAds
    let adSize: AdSize

    private var adUnitID: String {
        #if DEBUG
        return "ca-app-pub-3940256099942544/2435281174"
        #else
        return "ca-app-pub-6075450954432570/5611741670"
        #endif
    }

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: adSize)
        banner.adUnitID = adUnitID
        banner.rootViewController = Self.rootViewController()
        if canLoadAds && ConsentInformation.shared.canRequestAds {
            banner.load(Request())
        }
        return banner
    }

    func updateUIView(_ banner: BannerView, context: Context) {
        banner.rootViewController = Self.rootViewController()
        guard canLoadAds, ConsentInformation.shared.canRequestAds else { return }
        guard !isAdSizeEqualToSize(size1: banner.adSize, size2: adSize) else { return }
        banner.adSize = adSize
        banner.load(Request())
    }

    static func dismantleUIView(_ banner: BannerView, coordinator: ()) {
        banner.delegate = nil
        banner.rootViewController = nil
        banner.removeFromSuperview()
    }

    private static func rootViewController() -> UIViewController? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }?
            .rootViewController
    }
}
