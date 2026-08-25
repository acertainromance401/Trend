import CloudKit
import CryptoKit
import Foundation

enum CloudKitServiceError: Error {
    case notSignedIn
}

/// 오늘/어제 `KeywordCount`를 조회한 결과를 화면 계산용으로 옮겨 담는 값.
struct KeywordCountRecord {
    let normalizedKeyword: String
    let display: String
    let count: Int
}

/// CloudKit Public Database와의 통신만 담당하는 얇은 레이어.
/// 하루 1회 제한/정규화/모더레이션 같은 비즈니스 로직은 `KeywordStore`가 담당하고,
/// 이 서비스는 레코드 읽기/쓰기와 충돌 재시도 같은 CloudKit 고유의 세부사항만 다룬다.
final class CloudKitService {
    static let dailySubmissionType = "DailySubmission"
    static let keywordCountType = "KeywordCount"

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
    /// (로컬 UUID를 쓰면 삭제/재설치로 하루 1회 제한을 우회할 수 있어서 이 값을 대신 사용한다.)
    func userRecordID() async throws -> String {
        try await container.userRecordID().recordName
    }

    /// (userID, dateKey) 조합으로 오늘 이미 제출했는지 서버에 직접 물어본다.
    /// 로컬 캐시가 삭제되거나 다른 기기에서 실행되는 경우까지 감지하기 위한 재검증용.
    func hasSubmission(userID: String, dateKey: String) async throws -> Bool {
        let recordID = dailySubmissionRecordID(userID: userID, dateKey: dateKey)
        do {
            _ = try await db.record(for: recordID)
            return true
        } catch let error as CKError where error.code == .unknownItem {
            return false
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

    /// KeywordCount.count를 +1 한다. 동시에 여러 사용자가 같은 키워드를 제출해도 안전하도록
    /// 최신 레코드를 다시 읽고(optimistic concurrency) 서버 충돌 시 재시도한다.
    func incrementKeywordCount(
        countryCode: String, dateKey: String, display: String, normalized: String
    ) async throws {
        let recordID = keywordCountRecordID(countryCode: countryCode, dateKey: dateKey, normalized: normalized)
        var attempts = 0
        while true {
            attempts += 1
            var record: CKRecord
            do {
                record = try await db.record(for: recordID)
            } catch let error as CKError where error.code == .unknownItem {
                record = CKRecord(recordType: Self.keywordCountType, recordID: recordID)
            }

            let currentCount = (record["count"] as? Int) ?? 0
            record["count"] = currentCount + 1
            record["countryCode"] = countryCode
            record["dateKey"] = dateKey
            record["keyword"] = display
            record["normalizedKeyword"] = normalized
            record["updatedAt"] = Date()

            do {
                _ = try await db.save(record)
                print("🔵 [CloudKit] KeywordCount 저장 성공: \(recordID.recordName), count=\(record["count"] ?? -1)")
                return
            } catch let error as CKError where error.code == .serverRecordChanged && attempts < 5 {
                print("🟡 [CloudKit] KeywordCount 충돌, 재시도 \(attempts)회")
                continue
            } catch {
                print("🔴 [CloudKit] KeywordCount 저장 실패: \(error)")
                throw error
            }
        }
    }

    /// 특정 국가/날짜의 전체 키워드 집계를 가져온다.
    /// 주의: `countryCode`, `dateKey` 필드는 CloudKit Dashboard에서 Queryable로 설정되어 있어야 한다.
    func fetchKeywordCounts(countryCode: String, dateKey: String) async throws -> [KeywordCountRecord] {
        let predicate = NSPredicate(format: "countryCode == %@ AND dateKey == %@", countryCode, dateKey)
        let query = CKQuery(recordType: Self.keywordCountType, predicate: predicate)
        do {
            let (results, _) = try await db.records(matching: query, resultsLimit: 200)
            let mapped: [KeywordCountRecord] = results.compactMap { _, result in
                guard let record = try? result.get(),
                      let normalized = record["normalizedKeyword"] as? String,
                      let display = record["keyword"] as? String,
                      let count = record["count"] as? Int
                else { return nil }
                return KeywordCountRecord(normalizedKeyword: normalized, display: display, count: count)
            }
            print("🔵 [CloudKit] fetchKeywordCounts(\(countryCode), \(dateKey)) → \(mapped.count)건")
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

    private func keywordCountRecordID(countryCode: String, dateKey: String, normalized: String) -> CKRecord.ID {
        CKRecord.ID(recordName: "kw_\(countryCode)_\(dateKey)_\(Self.stableHash(normalized))")
    }

    /// 정규화된 키워드를 CKRecord 이름에 안전하게 쓸 수 있는 형태로 변환한다.
    private static func stableHash(_ value: String) -> String {
        let digest = SHA256.hash(data: Data(value.utf8))
        return digest.compactMap { String(format: "%02x", $0) }.joined().prefix(24).description
    }
}
