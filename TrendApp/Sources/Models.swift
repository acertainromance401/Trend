import Foundation

/// 서버에 저장될 Keyword 레코드를 로컬에서 흉내낸 모델.
/// 실제 서비스에서는 API 서버가 이 구조를 관리한다.
struct Keyword: Codable, Identifiable, Equatable {
    var id: String { normalized }
    let display: String
    let normalized: String
    var count: Int
    var previousRank: Int?
}

/// 화면에 표시할 때 순위/순위변동을 계산해서 붙인 값.
struct RankedKeyword: Identifiable {
    let id: String
    let display: String
    let normalized: String
    let count: Int
    let likeCount: Int
    let rank: Int
    let previousRank: Int?

    enum Trend {
        case up(Int)
        case down(Int)
        case same
        case new
    }

    var trend: Trend {
        guard let previousRank else { return .new }
        if previousRank == rank { return .same }
        if previousRank > rank { return .up(previousRank - rank) }
        return .down(rank - previousRank)
    }
}

struct PersonalHistoryEntry: Identifiable {
    let id: String
    let date: Date
    let keyword: String
    let rank: Int?
    let likeCount: Int?
}

/// 한 계정이 실제로 저장한 좋아요. 같은 단어라도 날짜·지역이 다르면 별개의 기록이다.
struct PersonalLikeEntry: Identifiable, Equatable {
    let dateKey: String
    let countryCode: String
    let keyword: String
    let normalized: String
    let date: Date

    var id: String { Self.identity(dateKey: dateKey, countryCode: countryCode, normalized: normalized) }

    static func identity(dateKey: String, countryCode: String, normalized: String) -> String {
        [dateKey, countryCode, normalized].map { "\($0.utf8.count):\($0)" }.joined()
    }

    init?(record: KeywordLikeRecord, timeZone: TimeZone = .current) {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.isLenient = false
        guard let day = formatter.date(from: record.dateKey),
              formatter.string(from: day) == record.dateKey,
              !record.normalizedKeyword.isEmpty else { return nil }
        dateKey = record.dateKey
        countryCode = record.countryCode
        keyword = record.display
        normalized = record.normalizedKeyword
        // 구버전 레코드는 저장된 날짜를 사용한다. 알 수 없는 시각을 현재 시각으로 만들지 않는다.
        date = record.likedAt ?? day
    }
}

struct PersonalLikeSnapshot {
    let entries: [PersonalLikeEntry]
    let keywordCount: Int

    init(entries: [PersonalLikeEntry], window: TrendWindow? = nil, cutoff: Date, search: String = "") {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        var unique: [String: PersonalLikeEntry] = [:]
        for entry in entries where entry.date <= cutoff && (window?.contains(entry.date) ?? true) {
            guard query.isEmpty || entry.keyword.localizedStandardContains(query)
                || entry.normalized.localizedStandardContains(KeywordNormalizer.normalize(query)) else { continue }
            if let previous = unique[entry.id], previous.date >= entry.date { continue }
            unique[entry.id] = entry
        }
        self.entries = unique.values.sorted { $0.date == $1.date ? $0.id < $1.id : $0.date > $1.date }
        keywordCount = Set(self.entries.map(\.normalized)).count
    }

    /// 조회 도중 성공한 저장/취소를 늦게 도착한 조회 응답이 덮어쓰지 못하게 한다.
    static func merging(_ entries: [PersonalLikeEntry], changes: [String: PersonalLikeEntry?]) -> [PersonalLikeEntry] {
        var result: [String: PersonalLikeEntry] = [:]
        for entry in entries { result[entry.id] = entry }
        for (id, entry) in changes { result[id] = entry }
        return Array(result.values)
    }
}

enum KeywordNormalizer {
    /// 보수적인 정규화만 적용한다: 앞뒤 공백 제거, 연속 공백 축소, 대소문자 통일, 유니코드 NFC.
    /// 서로 다른 의미의 단어를 과도하게 통합하는 유사어 병합(fuzzy matching)은 하지 않는다.
    static func normalize(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let collapsedWhitespace = trimmed.replacingOccurrences(
            of: "\\s+", with: " ", options: .regularExpression
        )
        return collapsedWhitespace
            .precomposedStringWithCanonicalMapping // NFC
            .lowercased()
    }
}
