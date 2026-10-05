import XCTest
import SwiftUI
import UIKit
@testable import Trend

final class TrendHistoryTests: XCTestCase {
    private let utc = TimeZone(secondsFromGMT: 0)!

    private func date(_ value: String) -> Date {
        ISO8601DateFormatter().date(from: "\(value)T12:00:00Z")!
    }

    func testWeekCrossesYearOnMonday() {
        let window = TrendWindow(period: .week, anchor: date("2026-01-01"), timeZone: utc)
        XCTAssertEqual(window.dayKey(window.start), "2025-12-29")
        XCTAssertEqual(window.dateKeys(through: date("2026-01-04")).count, 7)
        XCTAssertEqual(window.dayKey(window.end), "2026-01-05")
        XCTAssertEqual(window.shifted(by: -1).dayKey(window.shifted(by: -1).start), "2025-12-22")
    }

    func testLeapMonthAndYearIncludeLeapDay() {
        let month = TrendWindow(period: .month, anchor: date("2024-02-20"), timeZone: utc)
        XCTAssertEqual(month.dateKeys(through: date("2024-03-01")).count, 29)
        let year = TrendWindow(period: .year, anchor: date("2024-02-20"), timeZone: utc)
        XCTAssertEqual(year.dateKeys(through: date("2025-01-01")).count, 366)
        XCTAssertEqual(year.bucketDates.count, 12)
    }

    func testCutoffDoesNotIncludeTodayOrFutureDays() {
        let window = TrendWindow(period: .month, anchor: date("2026-09-09"), timeZone: utc)
        let beforeToday = window.calendar.startOfDay(for: date("2026-09-09")).addingTimeInterval(-1)
        XCTAssertEqual(window.dateKeys(through: beforeToday).last, "2026-09-08")
        XCTAssertEqual(window.dateKeys(through: date("2026-08-31")), [])
    }

    func testDaylightSavingDoesNotSkipOrDuplicateDates() {
        let window = TrendWindow(period: .week, anchor: date("2026-03-08"), timeZone: TimeZone(identifier: "America/New_York")!)
        let keys = window.dateKeys(through: date("2026-03-09"))
        XCTAssertEqual(keys.count, 7)
        XCTAssertEqual(Set(keys).count, 7)
        XCTAssertEqual(keys.last, "2026-03-08")
    }

    func testWholeKeywordListDeterministicRankingAndNoTruncation() {
        let window = TrendWindow(period: .month, anchor: date("2026-09-09"), timeZone: utc)
        var accumulator = HistoryAccumulator()
        for index in 0..<550 {
            accumulator.add(dateKey: "2026-09-01", normalized: "keyword-\(index)", display: "Keyword \(index)")
        }
        accumulator.add(dateKey: "2026-09-02", normalized: "keyword-0", display: "Keyword 0", count: 3)
        accumulator.add(dateKey: "2026-09-10", normalized: "future", display: "Future", count: 20)
        accumulator.add(dateKey: "2026-08-01", normalized: "outside", display: "Outside", count: 20)
        let snapshot = TrendHistorySnapshot(window: window, cutoff: date("2026-09-09"), records: accumulator.records)
        XCTAssertEqual(snapshot.keywords.count, 550)
        XCTAssertEqual(snapshot.totalCount, 553)
        XCTAssertEqual(snapshot.keywords.first?.normalized, "keyword-0")
        XCTAssertEqual(snapshot.keywords.first?.count, 4)
        XCTAssertEqual(snapshot.keywords[1].normalized, "keyword-1")
        XCTAssertEqual(snapshot.points().count, 9)
        XCTAssertEqual(snapshot.points(for: "keyword-0").map(\.count), [1, 3, 0, 0, 0, 0, 0, 0, 0])
        XCTAssertEqual(snapshot.points().reduce(0) { $0 + $1.count }, snapshot.totalCount)
    }

    func testYearGroupsByMonthAndExcludesFutureMonths() {
        let window = TrendWindow(period: .year, anchor: date("2026-09-09"), timeZone: utc)
        let records = [
            HistoricalKeywordCount(dateKey: "2026-01-01", normalized: "ai", display: "AI", count: 2),
            HistoricalKeywordCount(dateKey: "2026-01-31", normalized: "ai", display: "AI", count: 3),
            HistoricalKeywordCount(dateKey: "2026-09-08", normalized: "ai", display: "AI", count: 4)
        ]
        let snapshot = TrendHistorySnapshot(window: window, cutoff: date("2026-09-09"), records: records)
        XCTAssertEqual(snapshot.points(for: "ai").map(\.count), [5, 0, 0, 0, 0, 0, 0, 0, 4])
    }

    func testDateKeysRemainASCIIInLocalizedTitles() {
        let window = TrendWindow(period: .year, anchor: date("2026-09-09"), timeZone: utc)
        XCTAssertEqual(window.dayKey(window.start), "2026-01-01")
        for locale in ["ko", "en", "ja", "ar", "th_TH"] {
            XCTAssertFalse(window.title(locale: Locale(identifier: locale)).isEmpty)
            XCTAssertEqual(window.dateKeys(through: date("2026-01-02")), ["2026-01-01", "2026-01-02"])
        }
    }

    @MainActor
    func testHistoryCacheAndEmptyResultDoNotLeakOtherPeriods() async {
        let store = TrendHistoryStore()
        let cutoff = date("2026-09-09")
        let week = TrendWindow(period: .week, anchor: cutoff, timeZone: utc)
        await store.load(window: week, countryCode: "KR", cutoff: cutoff, preview: true)
        XCTAssertFalse(store.loadFailed)
        XCTAssertFalse(store.isLoading)
        XCTAssertEqual(store.snapshot?.window, week)
        XCTAssertFalse(store.snapshot!.keywords.isEmpty)
        let nextWeek = week.shifted(by: 1)
        await store.load(window: nextWeek, countryCode: "KR", cutoff: cutoff, preview: true)
        XCTAssertEqual(store.snapshot?.window, nextWeek)
        XCTAssertEqual(store.snapshot?.totalCount, 0)
        await store.load(window: week, countryCode: "KR", cutoff: cutoff, preview: true)
        XCTAssertEqual(store.snapshot?.window, week)
        XCTAssertFalse(store.snapshot!.keywords.isEmpty)
    }

    func testPersonalHistoryFiltersWeekMonthAndYearWithoutChangingRecords() {
        let cutoff = date("2026-09-09")
        let records = [
            PersonalHistoryEntry(id: "past-year", date: date("2025-09-09"), keyword: "Travel", rank: nil, likeCount: nil),
            PersonalHistoryEntry(id: "previous-month", date: date("2026-08-31"), keyword: "Coffee", rank: nil, likeCount: nil),
            PersonalHistoryEntry(id: "today", date: cutoff, keyword: " ai ", rank: 1, likeCount: 3),
            PersonalHistoryEntry(id: "previous-week", date: date("2026-09-03"), keyword: "Music", rank: nil, likeCount: nil),
            PersonalHistoryEntry(id: "monday", date: date("2026-09-07"), keyword: "AI", rank: nil, likeCount: nil),
            PersonalHistoryEntry(id: "future", date: date("2026-09-10"), keyword: "Future", rank: nil, likeCount: nil)
        ]
        let expected: [TrendPeriod: [String]] = [
            .week: ["today", "monday"],
            .month: ["today", "monday", "previous-week"],
            .year: ["today", "monday", "previous-week", "previous-month"]
        ]
        for period in TrendPeriod.allCases {
            let window = TrendWindow(period: period, anchor: cutoff, timeZone: utc)
            let snapshot = PersonalHistorySnapshot(entries: records, window: window, cutoff: cutoff)
            XCTAssertEqual(snapshot.entries.map(\.id), expected[period])
            XCTAssertEqual(snapshot.keywordCount, snapshot.entries.count - 1)
            XCTAssertEqual(snapshot.entries.first?.rank, 1)
            XCTAssertEqual(snapshot.entries.first?.likeCount, 3)
        }
        let previousYear = TrendWindow(period: .year, anchor: cutoff, timeZone: utc).shifted(by: -1)
        XCTAssertEqual(PersonalHistorySnapshot(entries: records, window: previousYear, cutoff: cutoff).entries.map(\.id), ["past-year"])
        let empty = PersonalHistorySnapshot(entries: records, window: previousYear.shifted(by: -1), cutoff: cutoff)
        XCTAssertTrue(empty.entries.isEmpty)
        XCTAssertEqual(empty.keywordCount, 0)
        XCTAssertEqual(records.count, 6)
    }

    func testPersonalHistoryUsesInclusiveStartExclusiveEndAndLeapDay() {
        let week = TrendWindow(period: .week, anchor: date("2026-01-01"), timeZone: utc)
        let records = [
            PersonalHistoryEntry(id: "before", date: week.start.addingTimeInterval(-1), keyword: "Before", rank: nil, likeCount: nil),
            PersonalHistoryEntry(id: "monday", date: week.start, keyword: "Monday", rank: nil, likeCount: nil),
            PersonalHistoryEntry(id: "sunday", date: week.end.addingTimeInterval(-1), keyword: "Sunday", rank: nil, likeCount: nil),
            PersonalHistoryEntry(id: "next-week", date: week.end, keyword: "Next", rank: nil, likeCount: nil)
        ]
        XCTAssertEqual(PersonalHistorySnapshot(entries: records, window: week, cutoff: week.end).entries.map(\.id), ["sunday", "monday"])

        let february = TrendWindow(period: .month, anchor: date("2024-02-29"), timeZone: utc)
        let leapRecords = [
            PersonalHistoryEntry(id: "leap-day", date: date("2024-02-29"), keyword: "Leap", rank: nil, likeCount: nil),
            PersonalHistoryEntry(id: "march", date: date("2024-03-01"), keyword: "March", rank: nil, likeCount: nil)
        ]
        XCTAssertEqual(PersonalHistorySnapshot(entries: leapRecords, window: february, cutoff: date("2024-03-02")).entries.map(\.id), ["leap-day"])
    }

    func testPersonalYearKeepsAllDailyRecordsAndStableOrdering() {
        let year = TrendWindow(period: .year, anchor: date("2024-09-09"), timeZone: utc)
        let records = (0..<366).map { index in
            PersonalHistoryEntry(
                id: "day-\(index)", date: year.calendar.date(byAdding: .day, value: index, to: year.start)!,
                keyword: index.isMultiple(of: 2) ? "AI" : " ai ", rank: nil, likeCount: nil
            )
        }
        let snapshot = PersonalHistorySnapshot(entries: records, window: year, cutoff: year.end)
        XCTAssertEqual(snapshot.entries.count, 366)
        XCTAssertEqual(snapshot.keywordCount, 1)
        XCTAssertEqual(snapshot.entries.first?.id, "day-365")
        XCTAssertEqual(snapshot.entries.last?.id, "day-0")
        XCTAssertEqual(PersonalHistorySnapshot(entries: Array(records.reversed()), window: year, cutoff: year.end).entries.map(\.id), snapshot.entries.map(\.id))
    }

    @MainActor
    func testExistingKeywordMergesTodayButNotPastOrOtherCountries() {
        let records = [
            DailySubmissionRecord(display: "AI", normalizedKeyword: KeywordNormalizer.normalize(" AI "), dateKey: "2026-09-09", countryCode: "KR"),
            DailySubmissionRecord(display: "ai", normalizedKeyword: KeywordNormalizer.normalize("ai"), dateKey: "2026-09-09", countryCode: "KR"),
            DailySubmissionRecord(display: "Music", normalizedKeyword: "music", dateKey: "2026-09-09", countryCode: "KR"),
            DailySubmissionRecord(display: "Music", normalizedKeyword: "music", dateKey: "2026-09-07", countryCode: "KR"),
            DailySubmissionRecord(display: "AI", normalizedKeyword: "ai", dateKey: "2026-09-08", countryCode: "KR"),
            DailySubmissionRecord(display: "AI", normalizedKeyword: "ai", dateKey: "2026-09-09", countryCode: "US")
        ]
        let counts = CloudKitService.aggregateSubmissions(records, countryCode: "KR", dateKey: "2026-09-09")
        XCTAssertEqual(counts.count, 2)
        XCTAssertEqual(counts.first { $0.normalizedKeyword == "ai" }?.count, 2)
        let ranked = KeywordStore.rank(counts.map {
            Keyword(display: $0.display, normalized: $0.normalizedKeyword, count: $0.count, previousRank: $0.normalizedKeyword == "ai" ? 3 : nil)
        }, likeCounts: ["music": 99])
        XCTAssertEqual(ranked.first?.normalized, "ai")
        XCTAssertEqual(ranked.first?.rank, 1)
        guard case .up(2) = ranked[0].trend else { return XCTFail("기존 키워드는 어제 대비 순위 변화 표시") }
        guard case .new = ranked[1].trend else { return XCTFail("어제 순위가 없으면 오늘 진입") }
    }

    private func like(_ day: String, keyword: String = "AI", country: String = "KR", likedAt: Date? = nil) -> PersonalLikeEntry {
        PersonalLikeEntry(record: KeywordLikeRecord(
            userID: "test-user", normalizedKeyword: KeywordNormalizer.normalize(keyword), display: keyword,
            dateKey: day, countryCode: country, likedAt: likedAt
        ), timeZone: utc)!
    }

    func testAllTimeLikesPreservePastYearsAndAllRegions() {
        let records = [
            like("2025-09-09", keyword: "Travel"),
            like("2026-08-31", country: "JP"),
            like("2026-09-07", keyword: " ai "),
            like("2026-09-09"),
            like("2026-09-10", keyword: "Future")
        ]
        let all = PersonalLikeSnapshot(entries: records, cutoff: date("2026-09-09"))
        XCTAssertEqual(all.entries.count, 4)
        XCTAssertEqual(all.keywordCount, 2)
        XCTAssertEqual(all.entries.last?.dateKey, "2025-09-09")
        XCTAssertEqual(Set(all.entries.map(\.countryCode)), ["KR", "JP"])
        for (period, count) in [(TrendPeriod.week, 2), (.month, 2), (.year, 3)] {
            let filtered = PersonalLikeSnapshot(entries: records, window: TrendWindow(period: period, anchor: date("2026-09-09"), timeZone: utc), cutoff: date("2026-09-09"))
            XCTAssertEqual(filtered.entries.count, count)
        }
        XCTAssertEqual(records.count, 5)
    }

    func testLikeDateFallbackValidationAndSearch() {
        let fallback = like("2024-02-29")
        XCTAssertEqual(TrendWindow(period: .month, anchor: fallback.date, timeZone: utc).dayKey(fallback.date), "2024-02-29")
        let actualTime = date("2026-09-08")
        XCTAssertEqual(like("2026-09-07", likedAt: actualTime).date, actualTime)
        let invalid = KeywordLikeRecord(userID: "test", normalizedKeyword: "ai", display: "AI", dateKey: "2026-02-30", countryCode: "KR")
        XCTAssertNil(PersonalLikeEntry(record: invalid, timeZone: utc))
        let matches = PersonalLikeSnapshot(entries: [like("2026-09-07"), like("2026-09-08", keyword: "Coffee")], cutoff: date("2026-09-09"), search: " AI ")
        XCTAssertEqual(matches.entries.map(\.normalized), ["ai"])
    }

    func testLikesIdentityDeduplicationAndStableOrder() {
        let first = like("2026-09-09")
        let otherCountry = like("2026-09-09", country: "US")
        let otherDay = like("2026-09-08")
        XCTAssertNotEqual(first.id, otherCountry.id)
        XCTAssertNotEqual(first.id, otherDay.id)
        let records = [first, otherCountry, otherDay, first]
        let a = PersonalLikeSnapshot(entries: records, cutoff: date("2026-09-09"))
        let b = PersonalLikeSnapshot(entries: Array(records.reversed()), cutoff: date("2026-09-09"))
        XCTAssertEqual(a.entries, b.entries)
        XCTAssertEqual(a.entries.count, 3)
        XCTAssertEqual(a.keywordCount, 1)
    }

    func testCanceledAndNewLikesWinOverStaleQuery() {
        let removed = like("2026-09-09")
        let previous = like("2026-09-08")
        let added = like("2026-09-09", keyword: "Music")
        var changes: [String: PersonalLikeEntry?] = [:]
        changes.updateValue(nil, forKey: removed.id)
        changes.updateValue(added, forKey: added.id)
        let merged = PersonalLikeSnapshot.merging([removed, previous], changes: changes)
        XCTAssertEqual(Set(merged.map(\.id)), [previous.id, added.id])
    }

    func testLikeHistoryKeepsMoreThanOneCloudKitPage() {
        let records = (0..<550).map { like("2026-09-09", keyword: "Keyword \($0)") }
        let snapshot = PersonalLikeSnapshot(entries: records, cutoff: date("2026-09-09"))
        XCTAssertEqual(snapshot.entries.count, 550)
        XCTAssertEqual(snapshot.keywordCount, 550)
    }

    func testKnownReviewSeedsAreNotLiveCommunityContent() {
        XCTAssertFalse(CloudKitService.isLiveRecord(userID: "review-seed-2026-09-11-kr-01"))
        XCTAssertFalse(CloudKitService.isLiveRecord(userID: "REVIEW-SEED-kr-02"))
        XCTAssertTrue(CloudKitService.isLiveRecord(userID: "_realCloudKitUser"))
        XCTAssertTrue(CloudKitService.isLiveRecord(userID: nil))
    }

    @MainActor
    func testRankTiesRemainDeterministicAndIndependentOfLikes() {
        let keywords = [
            Keyword(display: "Z", normalized: "z", count: 5, previousRank: 1),
            Keyword(display: "A", normalized: "a", count: 5, previousRank: 2)
        ]
        XCTAssertEqual(KeywordStore.rank(keywords, likeCounts: ["z": 999]).map(\.normalized), ["a", "z"])
    }

    @MainActor
    func testThemeColorsResolveAndTextContrastIsReadable() {
        func luminance(_ color: UIColor) -> Double {
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            color.getRed(&r, green: &g, blue: &b, alpha: &a)
            func linear(_ value: CGFloat) -> Double {
                let v = Double(value)
                return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
        }
        for style in [UIUserInterfaceStyle.light, .dark] {
            let traits = UITraitCollection(userInterfaceStyle: style)
            let background = luminance(UIColor(WavyColors.background).resolvedColor(with: traits))
            for color in [WavyColors.primary, WavyColors.secondaryText, WavyColors.text] {
                let text = luminance(UIColor(color).resolvedColor(with: traits))
                XCTAssertGreaterThanOrEqual((max(text, background) + 0.05) / (min(text, background) + 0.05), 4.5)
            }
            if style == .dark { XCTAssertLessThan(background, 0.1) } else { XCTAssertGreaterThan(background, 0.9) }
        }
    }
}