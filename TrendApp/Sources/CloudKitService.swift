import CloudKit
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

struct DailySubmissionRecord {
    let display: String
    let normalizedKeyword: String
}

/// CloudKit Public Database와의 통신만 담당하는 얇은 레이어.
/// 하루 1회 제한/정규화/모더레이션 같은 비즈니스 로직은 `KeywordStore`가 담당하고,
/// 이 서비스는 레코드 읽기/쓰기와 국가·날짜별 조회 같은 CloudKit 고유의 세부사항만 다룬다.
final class CloudKitService {
    static let dailySubmissionType = "DailySubmission"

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
            return DailySubmissionRecord(display: display, normalizedKeyword: normalizedKeyword)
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
            let (results, _) = try await db.records(matching: query, resultsLimit: 200)
            let submissions: [DailySubmissionRecord] = results.compactMap { _, result in
                guard let record = try? result.get(),
                      let normalized = record["normalizedKeyword"] as? String,
                      let display = record["keyword"] as? String
                else { return nil }
                return DailySubmissionRecord(display: display, normalizedKeyword: normalized)
            }

            var counts: [String: KeywordCountRecord] = [:]
            for submission in submissions {
                guard let current = counts[submission.normalizedKeyword] else {
                    counts[submission.normalizedKeyword] = KeywordCountRecord(
                        normalizedKeyword: submission.normalizedKeyword,
                        display: submission.display,
                        count: 1
                    )
                    continue
                }

                let display: String
                if submission.display.localizedCaseInsensitiveCompare(current.display) == .orderedAscending {
                    display = submission.display
                } else {
                    display = current.display
                }
                counts[submission.normalizedKeyword] = KeywordCountRecord(
                    normalizedKeyword: submission.normalizedKeyword,
                    display: display,
                    count: current.count + 1
                )
            }
            let mapped = Array(counts.values)
            print("🔵 [CloudKit] fetchKeywordCounts(\(countryCode), \(dateKey)) → \(mapped.count)개 키워드, \(submissions.count)건 제출")
            return mapped
        } catch {
            print("🔴 [CloudKit] fetchKeywordCounts 실패: \(error)")
            throw error
        }
    }

    // MARK: - Record IDs

    private func dailySubmissionRecordID(userID: String, dateKey: String) -> CKRecord.ID {
        CKRecord.ID(recordName: "sub_\(userID)_\(dateKey)")
    }

}
