import Combine
import Foundation

@MainActor
final class TrendHistoryStore: ObservableObject {
    @Published private(set) var snapshot: TrendHistorySnapshot?
    @Published private(set) var isLoading = false
    @Published private(set) var loadFailed = false

    private lazy var cloudKit = CloudKitService()
    private var requestID: UUID?
    private var cache: [String: (date: Date, snapshot: TrendHistorySnapshot)] = [:]

    func load(window: TrendWindow, countryCode: String, cutoff: Date, force: Bool = false, preview: Bool = false) async {
        let id = UUID()
        requestID = id
        let key = "\(countryCode)_\(window.id)_\(window.dayKey(cutoff))"
        if snapshot?.window != window || snapshot.map({ window.dayKey($0.cutoff) }) != window.dayKey(cutoff) {
            snapshot = nil
        }
        loadFailed = false
        if !force, let cached = cache[key], Date().timeIntervalSince(cached.date) < 300 {
            snapshot = cached.snapshot
            isLoading = false
            return
        }
        isLoading = true
        defer { if requestID == id { isLoading = false } }
        do {
            let records: [HistoricalKeywordCount]
            if preview {
                // 명시적 UI 촬영 모드에서만 사용. 실제 CloudKit에 저장하지 않는다.
                let samples = ["AI", "Coffee", "Travel", "Music", "Friends", "Running"]
                records = window.dateKeys(through: cutoff).enumerated().flatMap { index, date in
                    samples.enumerated().map { offset, keyword in
                        HistoricalKeywordCount(dateKey: date, normalized: keyword.lowercased(), display: keyword, count: (index * (offset + 2) + offset * 3) % 17 + 1)
                    }
                }
            } else {
                records = try await cloudKit.fetchTrendHistory(countryCode: countryCode, dateKeys: window.dateKeys(through: cutoff))
            }
            try Task.checkCancellation()
            guard requestID == id else { return }
            let result = TrendHistorySnapshot(window: window, cutoff: cutoff, records: records)
            snapshot = result
            if !preview {
                print("🔵 [CloudKit] history \(window.period.rawValue) \(countryCode): \(result.keywords.count) keywords, \(result.totalCount) submissions")
            }
            cache[key] = (Date(), result)
            if cache.count > 6, let oldest = cache.min(by: { $0.value.date < $1.value.date })?.key {
                cache.removeValue(forKey: oldest)
            }
        } catch {
            guard requestID == id, !Task.isCancelled else { return }
            loadFailed = true
            print("🔴 [CloudKit] 기간별 히스토리 조회 실패: \(error)")
        }
    }
}