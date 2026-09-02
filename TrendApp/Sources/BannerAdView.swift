import SwiftUI
import GoogleMobileAds

/// AdMob 배너 광고 뷰. 화면 너비에 맞춰 Adaptive Banner 크기를 사용한다.
/// 개발 단계에서는 반드시 구글 공식 테스트 광고 단위 ID를 사용한다.
struct BannerAdView: UIViewRepresentable {
    /// 실제 출시용 AdMob 광고 단위 ID (2026-08-27 발급, RankingView_Banner).
    var adUnitID: String = "ca-app-pub-6075450954432570/5611741670"

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView()
        banner.adUnitID = adUnitID
        banner.rootViewController = Self.topViewController()
        let width = UIScreen.main.bounds.width
        banner.adSize = currentOrientationAnchoredAdaptiveBanner(width: width)
        banner.load(Request())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {}

    private static func topViewController() -> UIViewController? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }?
            .rootViewController
    }
}
