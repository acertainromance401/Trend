import CloudKit
import CryptoKit
import Foundation

enum CloudKitServiceError: Error {
    case notSignedIn
}

/// 오늘/어제 `DailySubmission`을 집계한 결과를 화면 계산용으로 옮겨 담는 값.
struct KeywordCountRecord {
    let normalizedKeyword: String
    let display: String
    let count: Int
}

struct CountryTrendSummary: Identifiable {
    let countryCode: String
    let totalCount: Int
    let keywordCount: Int
    let keywords: [KeywordCountRecord]

    var id: String { countryCode }
}

struct DailySubmissionRecord {
    let display: String
    let normalizedKeyword: String
    let dateKey: String
    let countryCode: String
}

struct KeywordLikeRecord {
    let userID: String
    let normalizedKeyword: String
    let display: String
    let dateKey: String
    let countryCode: String
    var likedAt: Date? = nil
}

/// CloudKit Public Database와의 통신만 담당하는 얇은 레이어.
/// 하루 1회 제한/정규화/모더레이션 같은 비즈니스 로직은 `KeywordStore`가 담당하고,
/// 이 서비스는 레코드 읽기/쓰기와 국가·날짜별 조회 같은 CloudKit 고유의 세부사항만 다룬다.
final class CloudKitService {
    static let dailySubmissionType = "DailySubmission"
    static let keywordLikeType = "KeywordLike"

    private let container: CKContainer
    private let db: CKDatabase

    init() {
        container = CKContainer(identifier: "iCloud.com.trend.app.Trend")
        db = container.publicCloudDatabase
    }

    /// 사용자가 iCloud에 로그인되어 있는지 확인한다. Public DB 쓰기는 iCloud 계정이 필요하다.
    func accountStatus() async throws -> CKAccountStatus {
        try await container.accountStatus()
    }

    /// 현재 iCloud 계정에 연결된 고유 사용자 ID.
    /// 앱을 삭제하고 재설치해도, 같은 iCloud 계정으로 로그인되어 있는 한 동일한 값이 나온다.
    func userRecordID() async throws -> String {
        try await container.userRecordID().recordName
    }

    func submission(userID: String, dateKey: String) async throws -> DailySubmissionRecord? {
        let recordID = dailySubmissionRecordID(userID: userID, dateKey: dateKey)
        do {
            let record = try await db.record(for: recordID)
            guard let display = record["keyword"] as? String,
                  let normalizedKeyword = record["normalizedKeyword"] as? String
            else { return nil }
            return DailySubmissionRecord(
                display: display, normalizedKeyword: normalizedKeyword,
                dateKey: dateKey, countryCode: record["countryCode"] as? String ?? ""
            )
        } catch let error as CKError where error.code == .unknownItem {
            return nil
        }
    }

    /// 하루 1회 제출 기록을 원본 데이터로 저장한다. 레코드 이름을 결정적으로(userID+dateKey) 만들어서
    /// 같은 사용자가 같은 날 두 번 쓰려고 하면 CloudKit이 자연스럽게 "이미 존재"로 처리하게 한다.
    func createDailySubmission(
        userID: String, dateKey: String, countryCode: String, display: String, normalized: String
    ) async throws {
        let recordID = dailySubmissionRecordID(userID: userID, dateKey: dateKey)
        let record = CKRecord(recordType: Self.dailySubmissionType, recordID: recordID)
        record["userID"] = userID
        record["dateKey"] = dateKey
        record["countryCode"] = countryCode
        record["keyword"] = display
        record["normalizedKeyword"] = normalized
        do {
            _ = try await db.save(record)
            print("🔵 [CloudKit] DailySubmission 저장 성공: \(recordID.recordName)")
        } catch {
            print("🔴 [CloudKit] DailySubmission 저장 실패: \(error)")
            throw error
        }
    }

    /// 특정 국가/날짜의 원본 제출을 읽고, 키워드별 집계로 변환한다.
    /// 제출 레코드는 각 사용자가 자기 것만 생성하므로 공유 집계 레코드의 쓰기 권한이 필요 없다.
    /// 주의: `countryCode`, `dateKey` 필드는 CloudKit Dashboard에서 Queryable로 설정되어 있어야 한다.
    func fetchKeywordCounts(countryCode: String, dateKey: String) async throws -> [KeywordCountRecord] {
        let predicate = NSPredicate(format: "countryCode == %@ AND dateKey == %@", countryCode, dateKey)
        let query = CKQuery(recordType: Self.dailySubmissionType, predicate: predicate)
        do {
            let records = try await allRecords(matching: query)
            let submissions: [DailySubmissionRecord] = records.compactMap { record in
                guard Self.isLiveRecord(userID: record["userID"] as? String),
                    let normalized = record["normalizedKeyword"] as? String,
                      let display = record["keyword"] as? String
                else { return nil }
                return DailySubmissionRecord(
                    display: display, normalizedKeyword: normalized,
                    dateKey: dateKey, countryCode: countryCode
                )
            }

            let mapped = Self.aggregateSubmissions(submissions, countryCode: countryCode, dateKey: dateKey)
            print("🔵 [CloudKit] fetchKeywordCounts(\(countryCode), \(dateKey)) → \(mapped.count)개 키워드, \(submissions.count)건 제출")
            return mapped
        } catch {
            print("🔴 [CloudKit] fetchKeywordCounts 실패: \(error)")
            throw error
        }
    }

    /// 같은 국가·날짜의 정규화 키만 합쳐 과거 입력이 오늘 순위에 섞이지 않게 한다.
    static func aggregateSubmissions(_ submissions: [DailySubmissionRecord], countryCode: String, dateKey: String) -> [KeywordCountRecord] {
        var accumulator = HistoryAccumulator()
        for submission in submissions where submission.countryCode == countryCode && submission.dateKey == dateKey {
            accumulator.add(dateKey: dateKey, normalized: submission.normalizedKeyword, display: submission.display)
        }
        return accumulator.records.map {
            KeywordCountRecord(normalizedKeyword: $0.normalized, display: $0.display, count: $0.count)
        }
    }

    func fetchCountryTrends(dateKey: String) async throws -> [CountryTrendSummary] {
        let query = CKQuery(recordType: Self.dailySubmissionType, predicate: NSPredicate(format: "dateKey == %@", dateKey))
        let desiredKeys = ["countryCode", "keyword", "normalizedKeyword", "userID"]
        var (results, cursor) = try await db.records(matching: query, desiredKeys: desiredKeys)
        var countries: [String: [String: KeywordCountRecord]] = [:]
        while true {
            try Task.checkCancellation()
            for (_, result) in results {
                let record = try result.get()
                guard Self.isLiveRecord(userID: record["userID"] as? String),
                      let country = record["countryCode"] as? String,
                      let normalized = record["normalizedKeyword"] as? String, !normalized.isEmpty,
                      let display = record["keyword"] as? String else { continue }
                let code = country.uppercased()
                guard code.count == 2, code.utf8.allSatisfy({ (65...90).contains($0) }) else { continue }
                let previous = countries[code]?[normalized]
                countries[code, default: [:]][normalized] = KeywordCountRecord(
                    normalizedKeyword: normalized,
                    display: previous.map { min($0.display, display) } ?? display,
                    count: (previous?.count ?? 0) + 1
                )
            }
            guard let nextCursor = cursor else { break }
            (results, cursor) = try await db.records(continuingMatchFrom: nextCursor, desiredKeys: desiredKeys)
        }
        return countries.map { code, keywords in
            let sorted = keywords.values.sorted {
                $0.count == $1.count ? $0.normalizedKeyword < $1.normalizedKeyword : $0.count > $1.count
            }
            return CountryTrendSummary(
                countryCode: code,
                totalCount: sorted.reduce(0) { $0 + $1.count },
                keywordCount: sorted.count,
                keywords: Array(sorted.prefix(5))
            )
        }.sorted {
            $0.totalCount == $1.totalCount ? $0.countryCode < $1.countryCode : $0.totalCount > $1.totalCount
        }
    }

    /// 과거 Dashboard에 입력된 심사용 샘플은 보존하되 실제 참여자의 집계로 표시하지 않는다.
    static func isLiveRecord(userID: String?) -> Bool {
        !(userID?.lowercased().hasPrefix("review-seed") ?? false)
    }

    func createKeywordLike(
        userID: String,
        dateKey: String,
        countryCode: String,
        display: String,
        normalized: String
    ) async throws {
        let recordID = keywordLikeRecordID(userID: userID, dateKey: dateKey, countryCode: countryCode, normalized: normalized)
        let record = CKRecord(recordType: Self.keywordLikeType, recordID: recordID)
        record["userID"] = userID
        record["dateKey"] = dateKey
        record["countryCode"] = countryCode
        record["keyword"] = display
        record["normalizedKeyword"] = normalized
        record["likedAt"] = Date()

        do {
            _ = try await db.save(record)
        } catch let error as CKError where error.code == .serverRecordChanged {
            // 같은 계정의 다른 기기가 이미 생성한 좋아요도 성공으로 취급한다.
        }
    }

    func deleteKeywordLike(userID: String, dateKey: String, countryCode: String, normalized: String) async throws {
        let recordID = keywordLikeRecordID(userID: userID, dateKey: dateKey, countryCode: countryCode, normalized: normalized)
        do {
            _ = try await db.deleteRecord(withID: recordID)
        } catch let error as CKError where error.code == .unknownItem {
            // 다른 기기에서 이미 취소했다면 원하는 상태가 충족되어 있다.
        }
    }

    func fetchKeywordLikeCounts(countryCode: String, dateKey: String) async throws -> [KeywordCountRecord] {
        let predicate = NSPredicate(format: "countryCode == %@ AND dateKey == %@", countryCode, dateKey)
        let query = CKQuery(recordType: Self.keywordLikeType, predicate: predicate)
        let records = try await allRecords(matching: query)

        var counts: [String: KeywordCountRecord] = [:]
        for record in records {
            guard Self.isLiveRecord(userID: record["userID"] as? String),
                let normalized = record["normalizedKeyword"] as? String,
                  let display = record["keyword"] as? String
            else { continue }

            let current = counts[normalized] ?? KeywordCountRecord(normalizedKeyword: normalized, display: display, count: 0)
            counts[normalized] = KeywordCountRecord(
                normalizedKeyword: normalized,
                display: display,
                count: current.count + 1
            )
        }
        return Array(counts.values)
    }

    func fetchKeywordLikeHistory(userID: String, dateKey: String, countryCode: String) async throws -> [KeywordLikeRecord] {
        let predicate = NSPredicate(
            format: "userID == %@ AND dateKey == %@ AND countryCode == %@", userID, dateKey, countryCode
        )
        let query = CKQuery(recordType: Self.keywordLikeType, predicate: predicate)
        let records = try await allRecords(matching: query)
        return records.compactMap(Self.likeRecord)
    }

    /// 날짜·국가 제한 없이 본인 좋아요를 전부 읽는다. userID의 기존 Queryable 인덱스만 사용한다.
    func fetchAllKeywordLikes(userID: String) async throws -> [KeywordLikeRecord] {
        let query = CKQuery(recordType: Self.keywordLikeType, predicate: NSPredicate(format: "userID == %@", userID))
        return try await allRecords(matching: query).compactMap(Self.likeRecord)
    }

    private static func likeRecord(_ record: CKRecord) -> KeywordLikeRecord? {
        guard let userID = record["userID"] as? String,
              isLiveRecord(userID: userID),
              let normalized = record["normalizedKeyword"] as? String,
              let display = record["keyword"] as? String,
              let dateKey = record["dateKey"] as? String,
              let countryCode = record["countryCode"] as? String else { return nil }
        return KeywordLikeRecord(
            userID: userID, normalizedKeyword: normalized, display: display,
            dateKey: dateKey, countryCode: countryCode,
            likedAt: record["likedAt"] as? Date ?? record.creationDate
        )
    }

    // MARK: - History

    /// 문자열 날짜의 IN 검색을 31일 단위로 나누며 동시에 최대 3개 쿼리만 실행한다.
    /// countryCode/dateKey의 기존 Queryable 인덱스를 사용하고 첫 페이지에서 멈추지 않는다.
    func fetchTrendHistory(countryCode: String, dateKeys: [String]) async throws -> [HistoricalKeywordCount] {
        let chunks = stride(from: 0, to: dateKeys.count, by: 31).map {
            Array(dateKeys[$0..<min($0 + 31, dateKeys.count)])
        }
        return try await withThrowingTaskGroup(of: [HistoricalKeywordCount].self) { group in
            var next = 0
            for chunk in chunks.prefix(3) {
                group.addTask { try await self.fetchHistoryChunk(countryCode: countryCode, dateKeys: chunk) }
                next += 1
            }
            var records: [HistoricalKeywordCount] = []
            for try await result in group {
                try Task.checkCancellation()
                records.append(contentsOf: result)
                if next < chunks.count {
                    let chunk = chunks[next]
                    group.addTask { try await self.fetchHistoryChunk(countryCode: countryCode, dateKeys: chunk) }
                    next += 1
                }
            }
            return records
        }
    }

    private func fetchHistoryChunk(countryCode: String, dateKeys: [String]) async throws -> [HistoricalKeywordCount] {
        try Task.checkCancellation()
        let predicate = NSPredicate(format: "countryCode == %@ AND dateKey IN %@", countryCode, dateKeys)
        let query = CKQuery(recordType: Self.dailySubmissionType, predicate: predicate)
        let desiredKeys = ["dateKey", "keyword", "normalizedKeyword", "userID"]
        var (results, cursor) = try await db.records(matching: query, desiredKeys: desiredKeys)
        var accumulator = HistoryAccumulator()
        while true {
            try Task.checkCancellation()
            for (_, result) in results {
                let record = try result.get()
                guard Self.isLiveRecord(userID: record["userID"] as? String),
                      let day = record["dateKey"] as? String,
                      let display = record["keyword"] as? String,
                      let normalized = record["normalizedKeyword"] as? String else { continue }
                accumulator.add(dateKey: day, normalized: normalized, display: display)
            }
            guard let nextCursor = cursor else { break }
            (results, cursor) = try await db.records(continuingMatchFrom: nextCursor, desiredKeys: desiredKeys)
        }
        return accumulator.records
    }

    func fetchSubmissionHistory(userID: String) async throws -> [DailySubmissionRecord] {
        let query = CKQuery(recordType: Self.dailySubmissionType, predicate: NSPredicate(format: "userID == %@", userID))
        return try await allRecords(matching: query).compactMap { record in
            guard let display = record["keyword"] as? String,
                  let normalized = record["normalizedKeyword"] as? String,
                  let dateKey = record["dateKey"] as? String,
                  let countryCode = record["countryCode"] as? String else { return nil }
            return DailySubmissionRecord(display: display, normalizedKeyword: normalized, dateKey: dateKey, countryCode: countryCode)
        }.sorted { $0.dateKey > $1.dateKey }
    }

    /// CloudKit은 요청한 개수보다 적은 페이지를 반환할 수도 있으므로 cursor가 끝날 때까지 읽는다.
    /// 개별 레코드 오류도 전파해 불완전한 집계를 정상 데이터로 표시하지 않는다.
    private func allRecords(matching query: CKQuery) async throws -> [CKRecord] {
        var (results, cursor) = try await db.records(matching: query)
        var records = try results.map { try $0.1.get() }
        while let nextCursor = cursor {
            try Task.checkCancellation()
            (results, cursor) = try await db.records(continuingMatchFrom: nextCursor)
            records.append(contentsOf: try results.map { try $0.1.get() })
        }
        return records
    }

    private func dailySubmissionRecordID(userID: String, dateKey: String) -> CKRecord.ID {
        CKRecord.ID(recordName: "sub_\(userID)_\(dateKey)")
    }

    private func keywordLikeRecordID(userID: String, dateKey: String, countryCode: String, normalized: String) -> CKRecord.ID {
        let identity = [userID, dateKey, countryCode, normalized].map { "\($0.utf8.count):\($0)" }.joined()
        let digest = SHA256.hash(data: Data(identity.utf8)).map { String(format: "%02x", $0) }.joined()
        return CKRecord.ID(recordName: "like_\(digest)")
    }

}
