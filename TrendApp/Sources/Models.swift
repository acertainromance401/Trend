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
