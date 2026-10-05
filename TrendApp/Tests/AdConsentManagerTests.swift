import XCTest
@testable import Trend

@MainActor
final class AdConsentManagerTests: XCTestCase {
    private enum Failure: Error { case network }

    private final class Service: AdConsentService {
        var canRequestAds = false
        var privacyOptionsRequired = false
        var isActive = true
        var calls: [String] = []
        var onUpdate: (() async throws -> Void)?
        var onForm: (() async throws -> Void)?
        var onOptions: (() async throws -> Void)?
        var onTracking: (() async -> Void)?
        var onStart: (() async -> Void)?

        func updateConsent() async throws { calls.append("update"); try await onUpdate?() }
        func presentRequiredForm() async throws { calls.append("form"); try await onForm?() }
        func presentPrivacyOptions() async throws { calls.append("options"); try await onOptions?() }
        func requestTrackingIfNeeded() async { calls.append("tracking"); await onTracking?() }
        func startAds() async { calls.append("start"); await onStart?() }
    }

    func testNoAdvertisingBeforeUpdateAndFormComplete() async {
        let service = Service()
        service.canRequestAds = true // 이전 세션의 선택이 있어도 갱신/필수 양식보다 먼저 시작하지 않음.
        let manager = AdConsentManager(service: service)
        service.onUpdate = { XCTAssertFalse(manager.canLoadAds) }
        service.onForm = { XCTAssertFalse(manager.canLoadAds) }
        service.onStart = { XCTAssertFalse(manager.canLoadAds) }
        await manager.activate()
        XCTAssertEqual(service.calls, ["update", "form", "tracking", "start"])
        XCTAssertTrue(manager.canLoadAds)
        XCTAssertFalse(manager.isBusy)
    }

    func testNoConsentSkipsTrackingAndAdInitialization() async {
        let service = Service()
        let manager = AdConsentManager(service: service)
        await manager.activate()
        XCTAssertEqual(service.calls, ["update", "form"])
        XCTAssertFalse(manager.canLoadAds)
        XCTAssertFalse(manager.hasError)
    }

    func testUpdateFailureWithoutPriorPermissionKeepsAdsOff() async {
        let service = Service()
        service.onUpdate = { throw Failure.network }
        let manager = AdConsentManager(service: service)
        await manager.activate()
        XCTAssertEqual(service.calls, ["update"])
        XCTAssertFalse(manager.canLoadAds)
        XCTAssertTrue(manager.hasError)
        XCTAssertFalse(manager.isBusy)
    }

    func testUpdateFailureUsesOnlySDKApprovedPreviousState() async {
        let service = Service()
        service.canRequestAds = true
        service.onUpdate = { throw Failure.network }
        let manager = AdConsentManager(service: service)
        await manager.activate()
        XCTAssertEqual(service.calls, ["update", "tracking", "start"])
        XCTAssertTrue(manager.canLoadAds)
        XCTAssertTrue(manager.hasError)
    }

    func testRequiredFormFailureKeepsAdsOffAndRetryUpdatesAgain() async {
        let service = Service()
        service.privacyOptionsRequired = true
        service.onForm = { throw Failure.network }
        let manager = AdConsentManager(service: service)
        await manager.activate()
        XCTAssertFalse(manager.canLoadAds)
        XCTAssertTrue(manager.hasError)
        service.onForm = { service.canRequestAds = true }
        await manager.retry()
        XCTAssertEqual(service.calls, ["update", "form", "update", "form", "tracking", "start"])
        XCTAssertTrue(manager.canLoadAds)
        XCTAssertFalse(manager.hasError)
    }

    func testUpdateRetryIsNotMisroutedToStalePrivacyOptions() async {
        let service = Service()
        service.privacyOptionsRequired = true
        service.onUpdate = { throw Failure.network }
        let manager = AdConsentManager(service: service)
        await manager.activate()
        service.onUpdate = { service.canRequestAds = true }
        await manager.retry()
        XCTAssertEqual(service.calls, ["update", "update", "form", "tracking", "start"])
        XCTAssertTrue(manager.canLoadAds)
    }

    func testPrivacyChangeSuspendsOldBannerAndHonorsRevocation() async {
        let service = Service()
        service.canRequestAds = true
        service.privacyOptionsRequired = true
        let manager = AdConsentManager(service: service)
        await manager.activate()
        let oldRevision = manager.adRevision
        service.onOptions = {
            XCTAssertFalse(manager.canLoadAds)
            XCTAssertTrue(manager.isBusy)
            XCTAssertGreaterThan(manager.adRevision, oldRevision)
            service.canRequestAds = false
        }
        await manager.showPrivacyOptions()
        XCTAssertFalse(manager.canLoadAds)
        XCTAssertTrue(manager.privacyOptionsRequired)
        XCTAssertEqual(service.calls.filter { $0 == "start" }.count, 1)
    }

    func testPrivacyChangePermittingAdsRecreatesBannerWithoutRestartingSDK() async {
        let service = Service()
        service.canRequestAds = true // 제한 광고 허용도 true일 수 있다. 개인 맞춤 동의로 해석하지 않음.
        service.privacyOptionsRequired = true
        let manager = AdConsentManager(service: service)
        await manager.activate()
        let oldRevision = manager.adRevision
        await manager.showPrivacyOptions()
        XCTAssertTrue(manager.canLoadAds)
        XCTAssertGreaterThan(manager.adRevision, oldRevision)
        XCTAssertEqual(service.calls.filter { $0 == "start" }.count, 1)
    }

    func testPrivacyOptionsFailureCanBeRetriedWithoutRefreshing() async {
        let service = Service()
        service.privacyOptionsRequired = true
        service.onOptions = { throw Failure.network }
        let manager = AdConsentManager(service: service)
        await manager.activate()
        await manager.showPrivacyOptions()
        XCTAssertTrue(manager.hasError)
        service.onOptions = { service.canRequestAds = true }
        await manager.retry()
        XCTAssertEqual(service.calls, ["update", "form", "options", "options", "tracking", "start"])
        XCTAssertFalse(manager.hasError)
        XCTAssertTrue(manager.canLoadAds)
    }

    func testDisabledPreviewNeverContactsEitherSDK() async {
        let service = Service()
        service.canRequestAds = true
        service.privacyOptionsRequired = true
        let manager = AdConsentManager(service: service, isEnabled: false)
        await manager.activate()
        await manager.refreshConsent()
        await manager.showPrivacyOptions()
        XCTAssertTrue(service.calls.isEmpty)
        XCTAssertFalse(manager.canLoadAds)
        XCTAssertFalse(manager.privacyOptionsRequired)
    }

    func testBackgroundDefersUpdateAndRequiredPresentationUntilActive() async {
        let service = Service()
        service.isActive = false
        service.canRequestAds = true
        let manager = AdConsentManager(service: service)
        await manager.activate()
        XCTAssertTrue(service.calls.isEmpty)
        service.isActive = true
        service.onUpdate = { service.isActive = false }
        await manager.activate()
        XCTAssertEqual(service.calls, ["update"])
        XCTAssertFalse(manager.canLoadAds)
        service.isActive = true
        await manager.activate()
        XCTAssertEqual(service.calls, ["update", "form", "tracking", "start"])
        XCTAssertTrue(manager.canLoadAds)
    }

    func testBackgroundAfterTrackingDefersSDKStartup() async {
        let service = Service()
        service.canRequestAds = true
        service.onTracking = { service.isActive = false }
        let manager = AdConsentManager(service: service)
        await manager.activate()
        XCTAssertFalse(manager.canLoadAds)
        XCTAssertFalse(service.calls.contains("start"))
        service.isActive = true
        service.onTracking = nil
        await manager.activate()
        XCTAssertTrue(manager.canLoadAds)
        XCTAssertEqual(service.calls.filter { $0 == "update" }.count, 1)
    }

    func testConcurrentLifecycleCallsCannotDuplicateUpdateOrStartup() async {
        let service = Service()
        service.canRequestAds = true
        let entered = expectation(description: "consent update pending")
        var pending: CheckedContinuation<Void, Never>?
        service.onUpdate = {
            await withCheckedContinuation { continuation in
                pending = continuation
                entered.fulfill()
            }
        }
        let manager = AdConsentManager(service: service)
        let first = Task { await manager.activate() }
        await fulfillment(of: [entered], timeout: 2)
        await manager.activate()
        await manager.refreshConsent()
        await manager.showPrivacyOptions()
        XCTAssertEqual(service.calls, ["update"])
        XCTAssertFalse(manager.canLoadAds)
        pending?.resume()
        await first.value
        await manager.activate()
        XCTAssertEqual(service.calls.filter { $0 == "update" }.count, 1)
        XCTAssertEqual(service.calls.filter { $0 == "start" }.count, 1)
        XCTAssertTrue(manager.canLoadAds)
    }

    func testPrivacyOptionsAreNotPresentedWhereNotRequired() async {
        let service = Service()
        service.canRequestAds = true
        let manager = AdConsentManager(service: service)
        await manager.activate()
        let originalCalls = service.calls
        await manager.showPrivacyOptions()
        XCTAssertEqual(service.calls, originalCalls)
        XCTAssertFalse(manager.privacyOptionsRequired)
    }
}