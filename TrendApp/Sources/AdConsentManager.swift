import SwiftUI
import GoogleMobileAds
import UserMessagingPlatform
import AppTrackingTransparency

/// SDK 경계만 대체해 동의 실패·철회·중복 호출을 실제 광고 요청 없이 검증한다.
@MainActor
protocol AdConsentService: AnyObject {
    var canRequestAds: Bool { get }
    var privacyOptionsRequired: Bool { get }
    var isActive: Bool { get }
    func updateConsent() async throws
    func presentRequiredForm() async throws
    func presentPrivacyOptions() async throws
    func requestTrackingIfNeeded() async
    func startAds() async
}

@MainActor
final class GoogleAdConsentService: AdConsentService {
    var canRequestAds: Bool { ConsentInformation.shared.canRequestAds }
    var privacyOptionsRequired: Bool {
        ConsentInformation.shared.privacyOptionsRequirementStatus == .required
    }
    var isActive: Bool { UIApplication.shared.applicationState == .active }

    func updateConsent() async throws {
        // 매 실행 갱신. 자체 저장값, CloudKit ID, 강제 지역 또는 reset을 사용하지 않는다.
        try await ConsentInformation.shared.requestConsentInfoUpdate(with: RequestParameters())
    }

    func presentRequiredForm() async throws {
        // nil이면 SDK가 현재 최상위 화면을 찾아 sheet 위에서도 표시한다.
        try await ConsentForm.loadAndPresentIfRequired(from: nil)
    }

    func presentPrivacyOptions() async throws {
        try await ConsentForm.presentPrivacyOptionsForm(from: nil)
    }

    func requestTrackingIfNeeded() async {
        // UMP가 IDFA 메시지를 처리했다면 이미 결정되어 있으므로 중복 요청하지 않는다.
        guard isActive, ATTrackingManager.trackingAuthorizationStatus == .notDetermined else { return }
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            ATTrackingManager.requestTrackingAuthorization { _ in continuation.resume() }
        }
    }

    func startAds() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            MobileAds.shared.start { _ in continuation.resume() }
        }
    }
}

@MainActor
final class AdConsentManager: ObservableObject {
    @Published private(set) var canLoadAds = false
    @Published private(set) var privacyOptionsRequired = false
    @Published private(set) var isBusy = false
    @Published private(set) var hasError = false
    @Published private(set) var adRevision = 0

    private let service: AdConsentService
    private let isEnabled: Bool
    private var hasRequestedConsent = false
    private var needsFormPresentation = false
    private var hasStartedAds = false
    private var retryPrivacyOptions = false

    init(service: AdConsentService, isEnabled: Bool = true) {
        self.service = service
        self.isEnabled = isEnabled
    }

    func activate() async {
        guard isEnabled, service.isActive, !isBusy else { return }
        if !hasRequestedConsent {
            await refreshConsent()
        } else {
            isBusy = true
            defer { isBusy = false }
            if needsFormPresentation { await presentRequiredForm() }
            await enableAdsIfAllowed()
        }
    }

    /// 초기 오류는 앱 이용을 막지 않는다. 정보 화면에서 사용자가 직접 재시도할 수 있다.
    func refreshConsent() async {
        guard isEnabled, service.isActive, !isBusy else { return }
        retryPrivacyOptions = false
        beginConsentOperation()
        defer { isBusy = false }
        hasRequestedConsent = true
        do {
            try await service.updateConsent()
            privacyOptionsRequired = service.privacyOptionsRequired
            needsFormPresentation = true
            if service.isActive { await presentRequiredForm() }
        } catch {
            hasError = true
            privacyOptionsRequired = service.privacyOptionsRequired
        }
        await enableAdsIfAllowed()
    }

    /// 동의 변경 중 기존 배너를 제거하고 완료 후 새 선택으로 다시 만든다.
    func showPrivacyOptions() async {
        guard isEnabled, service.isActive, !isBusy, privacyOptionsRequired else { return }
        retryPrivacyOptions = true
        beginConsentOperation()
        defer { isBusy = false }
        do {
            try await service.presentPrivacyOptions()
        } catch {
            hasError = true
        }
        privacyOptionsRequired = service.privacyOptionsRequired
        await enableAdsIfAllowed()
    }

    func retry() async {
        // 갱신 실패를 오래된 privacyOptionsRequired만 보고 설정 양식 재시도로 바꾸지 않는다.
        if retryPrivacyOptions && privacyOptionsRequired {
            await showPrivacyOptions()
        } else {
            await refreshConsent()
        }
    }

    private func beginConsentOperation() {
        isBusy = true
        hasError = false
        canLoadAds = false
        // SwiftUI가 false→true를 한 프레임으로 합쳐도 기존 광고를 재사용하지 않는다.
        adRevision += 1
    }

    private func presentRequiredForm() async {
        needsFormPresentation = false
        do {
            try await service.presentRequiredForm()
        } catch {
            hasError = true
        }
        privacyOptionsRequired = service.privacyOptionsRequired
    }

    private func enableAdsIfAllowed() async {
        // canRequestAds는 개인 맞춤 광고 동의 여부가 아니다. 광고 유형은 SDK가 결정한다.
        // 오류 시에도 SDK가 이전의 유효한 선택으로 허용한 경우에만 광고를 재개한다.
        guard !needsFormPresentation, service.isActive, service.canRequestAds else {
            canLoadAds = false
            return
        }
        await service.requestTrackingIfNeeded()
        guard service.isActive, service.canRequestAds else {
            canLoadAds = false
            return
        }
        if !hasStartedAds {
            hasStartedAds = true
            await service.startAds()
        }
        canLoadAds = service.isActive && service.canRequestAds
    }
}

struct AdPrivacyControls: View {
    @ObservedObject var consent: AdConsentManager

    var body: some View {
        if consent.privacyOptionsRequired {
            Button {
                Task { await consent.showPrivacyOptions() }
            } label: {
                Label("광고 개인정보 설정", systemImage: "hand.raised").frame(minHeight: 44)
            }
            .disabled(consent.isBusy)
            .accessibilityIdentifier("app.adPrivacy")
        }
        if consent.hasError {
            Text("광고 개인정보 설정을 불러오지 못했어요. 앱은 계속 사용할 수 있어요.")
                .font(.footnote)
                .foregroundStyle(WavyColors.secondaryText)
                .accessibilityIdentifier("app.adPrivacy.error")
            Button("다시 시도") {
                Task { await consent.retry() }
            }
            .frame(minHeight: 44)
            .disabled(consent.isBusy)
            .accessibilityIdentifier("app.adPrivacy.retry")
        }
    }
}