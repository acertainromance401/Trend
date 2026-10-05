import Combine
import Foundation

@MainActor
final class GlobeTrendStore: ObservableObject {
    @Published private(set) var countries: [CountryTrendSummary] = []
    @Published private(set) var isLoading = false
    @Published private(set) var hasLoaded = false
    @Published private(set) var loadFailed = false

    private lazy var cloudKit = CloudKitService()
    private var loadedDay: String?
    private var loadedAt: Date?
    private var requestID: UUID?

    var totalCount: Int { countries.reduce(0) { $0 + $1.totalCount } }
    var maximumCount: Int { countries.map(\.totalCount).max() ?? 0 }

    static func dayKey(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    func summary(for code: String) -> CountryTrendSummary? {
        countries.first { $0.countryCode == code }
    }

    func load(day: String, force: Bool = false) async {
        if loadedDay != day {
            countries = []
            hasLoaded = false
            loadedAt = nil
            requestID = nil
        }
        if !force, loadedDay == day, let loadedAt, Date().timeIntervalSince(loadedAt) < 300 { return }
        let id = UUID()
        requestID = id
        loadedDay = day
        isLoading = true
        loadFailed = false
        defer { if requestID == id { isLoading = false } }
        do {
            let result = try await cloudKit.fetchCountryTrends(dateKey: day)
            try Task.checkCancellation()
            guard requestID == id else { return }
            countries = result
            hasLoaded = true
            loadedAt = Date()
        } catch {
            guard requestID == id, !Task.isCancelled else { return }
            loadFailed = true
        }
    }
}

struct GlobeCountry: Identifiable {
    let code: String
    var id: String { code }
    var name: String { Locale.current.localizedString(forRegionCode: code) ?? code }

    static var all: [GlobeCountry] {
        Locale.Region.isoRegions.compactMap { region -> GlobeCountry? in
            let code = region.identifier
            guard code.count == 2, code.utf8.allSatisfy({ (65...90).contains($0) }) else { return nil }
            return GlobeCountry(code: code)
        }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}