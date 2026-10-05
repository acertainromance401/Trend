import Foundation

enum TrendPeriod: String, CaseIterable, Identifiable, Sendable {
    case week, month, year

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .week: "주"
        case .month: "월"
        case .year: "년"
        }
    }

    var currentTitleKey: String {
        switch self {
        case .week: "이번 주"
        case .month: "이번 달"
        case .year: "올해"
        }
    }

    var component: Calendar.Component {
        switch self {
        case .week: .weekOfYear
        case .month: .month
        case .year: .year
        }
    }
}

/// 집계 경계는 그레고리력·기기 시간대, 주간은 월요일~일요일로 고정한다.
/// 서버 날짜 키는 표시 언어(아랍 숫자, 불기 등)의 영향을 받지 않는다.
struct TrendWindow: Hashable, Sendable {
    let period: TrendPeriod
    let start: Date
    let end: Date
    let calendar: Calendar

    init(period: TrendPeriod, anchor: Date, timeZone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        let interval = calendar.dateInterval(of: period.component, for: anchor)!
        self.period = period
        self.start = interval.start
        self.end = interval.end
        self.calendar = calendar
    }

    var id: String { "\(period.rawValue)_\(dayKey(start))_\(calendar.timeZone.identifier)" }

    func shifted(by amount: Int) -> TrendWindow {
        let anchor = calendar.date(byAdding: period.component, value: amount, to: start) ?? start
        return TrendWindow(period: period, anchor: anchor, timeZone: calendar.timeZone)
    }

    func contains(_ date: Date) -> Bool { date >= start && date < end }

    func dayKey(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    func dateKeys(through cutoff: Date) -> [String] {
        let upperBound = min(end, calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: cutoff))!)
        var date = start
        var keys: [String] = []
        while date < upperBound {
            keys.append(dayKey(date))
            date = calendar.date(byAdding: .day, value: 1, to: date)!
        }
        return keys
    }

    var bucketDates: [Date] {
        let component: Calendar.Component = period == .year ? .month : .day
        var date = start
        var dates: [Date] = []
        while date < end {
            dates.append(date)
            date = calendar.date(byAdding: component, value: 1, to: date)!
        }
        return dates
    }

    func bucketKey(for dayKey: String) -> String {
        period == .year ? String(dayKey.prefix(7)) : dayKey
    }

    func title(locale: Locale = .current) -> String {
        if period == .week {
            let formatter = DateIntervalFormatter()
            formatter.locale = locale
            formatter.calendar = calendar
            formatter.timeZone = calendar.timeZone
            formatter.dateStyle = .medium
            formatter.timeStyle = .none
            return formatter.string(from: start, to: calendar.date(byAdding: .day, value: -1, to: end)!)
        }
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.setLocalizedDateFormatFromTemplate(period == .year ? "yyyy" : "yyyyMMMM")
        return formatter.string(from: start)
    }
}

struct HistoricalKeywordCount: Sendable {
    let dateKey: String
    let normalized: String
    let display: String
    let count: Int
}

/// 한 페이지씩 줄여 담아 사용자별 원본 레코드 전체를 메모리에 보관하지 않는다.
struct HistoryAccumulator: Sendable {
    private struct Key: Hashable, Sendable {
        let dateKey: String
        let normalized: String
    }
    private var counts: [Key: HistoricalKeywordCount] = [:]

    mutating func add(dateKey: String, normalized: String, display: String, count: Int = 1) {
        guard !normalized.isEmpty, count > 0 else { return }
        let key = Key(dateKey: dateKey, normalized: normalized)
        let previous = counts[key]
        counts[key] = HistoricalKeywordCount(
            dateKey: dateKey, normalized: normalized,
            display: previous.map { min($0.display, display) } ?? display,
            count: (previous?.count ?? 0) + count
        )
    }

    var records: [HistoricalKeywordCount] { Array(counts.values) }
}

struct TrendChartPoint: Identifiable, Sendable {
    let date: Date
    let count: Int
    var id: Date { date }
}

struct TrendHistoryKeyword: Identifiable, Sendable {
    let normalized: String
    let display: String
    let count: Int
    let rank: Int
    var id: String { normalized }
}

/// 본인의 전체 기록에서 선택한 기간만 추린다. 원본 기록이나 과거 순위를 재작성하지 않는다.
struct PersonalHistorySnapshot {
    let entries: [PersonalHistoryEntry]
    let keywordCount: Int

    init(entries: [PersonalHistoryEntry], window: TrendWindow, cutoff: Date) {
        let filtered = entries.filter { window.contains($0.date) && $0.date <= cutoff }.sorted {
            $0.date == $1.date ? $0.id < $1.id : $0.date > $1.date
        }
        self.entries = filtered
        self.keywordCount = Set(filtered.map { KeywordNormalizer.normalize($0.keyword) }).count
    }
}

struct TrendHistorySnapshot: Sendable {
    let window: TrendWindow
    let cutoff: Date
    let keywords: [TrendHistoryKeyword]
    let totalCount: Int
    private let buckets: [String: [String: Int]]

    init(window: TrendWindow, cutoff: Date, records: [HistoricalKeywordCount]) {
        self.window = window
        self.cutoff = cutoff
        let validDays = Set(window.dateKeys(through: cutoff))
        var totals: [String: (display: String, count: Int)] = [:]
        var buckets: [String: [String: Int]] = [:]
        for record in records where validDays.contains(record.dateKey) && record.count > 0 {
            let previous = totals[record.normalized]
            totals[record.normalized] = (
                previous.map { min($0.display, record.display) } ?? record.display,
                (previous?.count ?? 0) + record.count
            )
            buckets[window.bucketKey(for: record.dateKey), default: [:]][record.normalized, default: 0] += record.count
        }
        let sorted = totals.sorted {
            $0.value.count == $1.value.count ? $0.key < $1.key : $0.value.count > $1.value.count
        }
        self.keywords = sorted.enumerated().map { index, item in
            TrendHistoryKeyword(normalized: item.key, display: item.value.display, count: item.value.count, rank: index + 1)
        }
        self.totalCount = totals.values.reduce(0) { $0 + $1.count }
        self.buckets = buckets
    }

    func points(for normalized: String? = nil) -> [TrendChartPoint] {
        window.bucketDates.filter { $0 <= cutoff }.map { date in
            let values = buckets[window.bucketKey(for: window.dayKey(date))] ?? [:]
            return TrendChartPoint(date: date, count: normalized.map { values[$0] ?? 0 } ?? values.values.reduce(0, +))
        }
    }
}