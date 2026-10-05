import Foundation
import CloudKit
import Combine

/// CloudKit Public Database를 소스로 쓰는 키워드 스토어.
/// - 하루 1회 제출 여부: 로컬 캐시로 즉시 렌더링한 뒤, CloudKit의 DailySubmission 존재 여부로 재검증한다.
/// - 랭킹: 오늘/어제의 국가별 DailySubmission을 집계해 순위와 순위 변동을 계산한다.
/// - 국가: 별도 설정 화면 없이 기기의 현재 지역(Locale)을 그대로 사용한다.
@MainActor
final class KeywordStore: ObservableObject {
    @Published private(set) var keywords: [Keyword] = []
    @Published private(set) var lastSubmissionDate: Date?
    @Published private(set) var todaysKeywordDisplay: String?
    @Published private(set) var todaysKeywordNormalized: String?
    @Published private(set) var likeCounts: [String: Int] = [:]
    @Published private(set) var likedKeywords: Set<String> = []
    @Published private(set) var personalHistory: [PersonalHistoryEntry] = []
    @Published private(set) var personalLikes: [PersonalLikeEntry] = []
    @Published private(set) var isLoadingPersonalLikes = false
    @Published private(set) var personalLikesLoadFailed = false
    @Published private(set) var hasLoadedPersonalLikes = false
    @Published var submissionError: String?
    @Published private(set) var isLoading = false
    @Published private(set) var hasLoadedRanking = false
    @Published private(set) var hasLoadedPreviousRanking = false
    @Published private(set) var rankingLoadFailed = false
    @Published private(set) var iCloudUnavailable = false
    @Published private(set) var pendingLikeKeywords: Set<String> = []
    @Published private(set) var hasLoadedLikes = false
    @Published private(set) var likeLoadFailed = false
    @Published var likeError: String?
    @Published private(set) var historyLoadFailed = false
    @Published private(set) var isLoadingHistory = false

    let countryCode: String = Locale.current.region?.identifier ?? "KR"
    private var rankingRequestID: UUID?
    private var personalLikesRequestID: UUID?
    private var personalLikeChanges: [String: PersonalLikeEntry?] = [:]
    private var accountGeneration = UUID()

    /// App Store 스크린샷 촬영용 더미 데이터 모드.
    /// Xcode 스킴의 "Arguments Passed On Launch"에 `-uiScreenshotMode`를 추가하면 활성화되며,
    /// CloudKit 통신 없이 고정된 랭킹 데이터를 즉시 보여준다.
    #if DEBUG
    static let isRankingScreenshotMode = ProcessInfo.processInfo.arguments.contains("-uiScreenshotMode")
    static let isInputScreenshotMode = ProcessInfo.processInfo.arguments.contains("-uiInputScreenshotMode")
    #else
    static let isRankingScreenshotMode = false
    static let isInputScreenshotMode = false
    #endif
    static let isScreenshotMode = isRankingScreenshotMode || isInputScreenshotMode
    static let screenshotLocale: String = {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-uiScreenshotLocale"), arguments.indices.contains(index + 1) else {
            return "ko"
        }
        return arguments[index + 1]
    }()

    private lazy var cloudKit = CloudKitService()
    private let defaults = UserDefaults.standard
    private let lastSubmissionKey = "trend.lastSubmissionDate"
    private let todaysKeywordNormalizedKey = "trend.todaysKeywordNormalized"
    private let todaysKeywordDisplayKey = "trend.todaysKeywordDisplay"

    /// 난수/재설치로 바뀔 수 있는 로컬 UUID 대신, iCloud 계정에 묶인 ID를 사용한다.
    /// 앱 삭제 후 재설치해도 같은 iCloud 계정이면 같은 값이 나와서 일일 제출 제한 우회를 막는다.
    private var cachedUserID: String?

    private func resolveUserID() async throws -> String {
        let generation = accountGeneration
        let id = try await cloudKit.userRecordID()
        guard generation == accountGeneration else { throw CloudKitServiceError.notSignedIn }
        if cachedUserID != id {
            likedKeywords = []
            personalHistory = []
            personalLikes = []
            personalLikeChanges = [:]
            hasLoadedPersonalLikes = false
            personalLikesLoadFailed = false
        }
        cachedUserID = id
        return id
    }

    /// 명백한 유해 콘텐츠만 차단한다. 일반적인 욕설/비속어는 허용한다.
    private let blockedPatterns = [
        "씨발년", "개새끼야", // 특정 개인 대상 공격성 표현 예시 (자동 필터는 신고와 병행)
    ]

    init() {
        if Self.isRankingScreenshotMode {
            loadScreenshotDummyData()
            likeCounts = defaultLikeCounts()
            hasLoadedLikes = true
            seedHistoryData()
            return
        }
        if Self.isInputScreenshotMode { return }
        loadLocalCache()
    }

    var hasSubmittedToday: Bool {
        guard let lastSubmissionDate else { return false }
        return Calendar.current.isDateInToday(lastSubmissionDate)
    }

    var rankedKeywords: [RankedKeyword] {
        Self.rank(keywords, likeCounts: likeCounts)
    }

    var rankedKeywordsByLikes: [RankedKeyword] {
        Self.rankByLikes(keywords, likeCounts: likeCounts)
    }

    var myRankedKeyword: RankedKeyword? {
        guard let mine = todaysKeywordNormalized else { return nil }
        return rankedKeywords.first { $0.normalized == mine }
    }

    func likeCount(for normalized: String) -> Int {
        likeCounts[normalized] ?? 0
    }

    func toggleLike(for normalized: String, display: String) {
        guard hasSubmittedToday, hasLoadedLikes, !isLoading,
              !pendingLikeKeywords.contains(normalized) else { return }
        if Self.isScreenshotMode {
            applyLikeChange(for: normalized, display: display)
            return
        }
        let removing = likedKeywords.contains(normalized)
        let dateKey = Self.dateKey(for: Date())
        let generation = accountGeneration
        let previousUserID = cachedUserID
        pendingLikeKeywords.insert(normalized)
        likeError = nil
        Task {
            defer { pendingLikeKeywords.remove(normalized) }
            do {
                let userID = try await resolveUserID()
                guard generation == accountGeneration, previousUserID == nil || previousUserID == userID else { return }
                if removing {
                    try await cloudKit.deleteKeywordLike(userID: userID, dateKey: dateKey, countryCode: countryCode, normalized: normalized)
                } else {
                    try await cloudKit.createKeywordLike(userID: userID, dateKey: dateKey, countryCode: countryCode, display: display, normalized: normalized)
                }
                    guard dateKey == Self.dateKey(for: Date()), userID == cachedUserID,
                        generation == accountGeneration else { return }
                // 서버 저장이 성공한 뒤에만 UI 수치를 바꾼다.
                if removing { likedKeywords.insert(normalized) } else { likedKeywords.remove(normalized) }
                applyLikeChange(for: normalized, display: display)
            } catch {
                guard generation == accountGeneration else { return }
                likeError = NSLocalizedString("좋아요를 저장하지 못했어요. 다시 시도해주세요.", comment: "좋아요 저장 실패")
            }
        }
    }

    private func applyLikeChange(for normalized: String, display: String) {
        let now = Date()
        let dateKey = Self.dateKey(for: now)
        let entryID = PersonalLikeEntry.identity(dateKey: dateKey, countryCode: countryCode, normalized: normalized)
        if likedKeywords.contains(normalized) {
            likedKeywords.remove(normalized)
            likeCounts[normalized] = max((likeCounts[normalized] ?? 0) - 1, 0)
            personalLikes.removeAll { $0.id == entryID }
            if isLoadingPersonalLikes { personalLikeChanges.updateValue(nil, forKey: entryID) }
        } else {
            likedKeywords.insert(normalized)
            likeCounts[normalized] = (likeCounts[normalized] ?? 0) + 1
            if let entry = PersonalLikeEntry(record: KeywordLikeRecord(
                userID: cachedUserID ?? "preview", normalizedKeyword: normalized, display: display,
                dateKey: dateKey, countryCode: countryCode, likedAt: now
            )) {
                personalLikes.removeAll { $0.id == entry.id }
                personalLikes.append(entry)
                if isLoadingPersonalLikes { personalLikeChanges.updateValue(entry, forKey: entry.id) }
            }
        }

        if normalized == todaysKeywordNormalized {
            personalHistory = personalHistory.map {
                Calendar.current.isDateInToday($0.date) && KeywordNormalizer.normalize($0.keyword) == normalized ? PersonalHistoryEntry(
                    id: $0.id,
                    date: $0.date,
                    keyword: $0.keyword,
                    rank: $0.rank,
                    likeCount: likeCounts[normalized] ?? 0
                ) : $0
            }
        }

    }

    /// 앱 실행/포그라운드 복귀 시 로컬 캐시와 CloudKit 상태를 맞추고 최신 랭킹을 불러온다.
    func refreshFromCloud() async {
        guard !Self.isScreenshotMode, !isLoading, pendingLikeKeywords.isEmpty else { return }
        isLoading = true
        defer { isLoading = false }
        if !hasSubmittedToday {
            todaysKeywordDisplay = nil
            todaysKeywordNormalized = nil
            keywords = []
            likedKeywords = []
            likeCounts = [:]
            hasLoadedRanking = false
            hasLoadedPreviousRanking = false
            hasLoadedLikes = false
        }

        let canCheckSubmission: Bool
        do {
            let status = try await cloudKit.accountStatus()
            iCloudUnavailable = (status != .available)
            if iCloudUnavailable {
                cachedUserID = nil
                likedKeywords = []
                personalHistory = []
                personalLikes = []
                personalLikeChanges = [:]
                hasLoadedPersonalLikes = false
            }
            print("🔵 [CloudKit] accountStatus = \(status.rawValue) (1=available)")
            canCheckSubmission = (status == .available)
        } catch {
            print("🔴 [CloudKit] accountStatus 조회 실패: \(error)")
            iCloudUnavailable = true
            canCheckSubmission = false
        }

        if canCheckSubmission {
            let dateKey = Self.dateKey(for: Date())
            do {
                let userID = try await resolveUserID()
                let serverSubmission = try await cloudKit.submission(userID: userID, dateKey: dateKey)
                if let serverSubmission {
                    lastSubmissionDate = Date()
                    todaysKeywordDisplay = serverSubmission.display
                    todaysKeywordNormalized = serverSubmission.normalizedKeyword
                } else {
                    lastSubmissionDate = nil
                    todaysKeywordNormalized = nil
                    todaysKeywordDisplay = nil
                }
                saveLocalCache()
            } catch {
                // 네트워크 오류 시 로컬 캐시를 그대로 신뢰한다 (오프라인 우선 UX).
            }
        }

        if hasSubmittedToday {
            await loadRanking()
        }
    }

    private func loadRanking() async {
        let requestID = UUID()
        rankingRequestID = requestID
        let timeoutTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 15_000_000_000)
            guard !Task.isCancelled,
                  let self,
                  self.rankingRequestID == requestID
            else { return }
            self.rankingLoadFailed = true
            self.hasLoadedRanking = true
        }
        defer {
            timeoutTask.cancel()
            if rankingRequestID == requestID { rankingRequestID = nil }
        }

        let today = Self.dateKey(for: Date())
        let yesterday = Self.dateKey(for: Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date())

        rankingLoadFailed = false
        likeLoadFailed = false
        do {
            async let todayCounts = cloudKit.fetchKeywordCounts(countryCode: countryCode, dateKey: today)
            async let yesterdayCounts = cloudKit.fetchKeywordCounts(countryCode: countryCode, dateKey: yesterday)
            async let likeCountsToday = cloudKit.fetchKeywordLikeCounts(countryCode: countryCode, dateKey: today)
            let todayResult = try await todayCounts
            let yesterdayResult = try? await yesterdayCounts
            guard rankingRequestID == requestID else { return }

            // 조회 실패를 '어제 기록 없음'으로 오해해 오늘 진입 배지를 붙이지 않는다.
            hasLoadedPreviousRanking = yesterdayResult != nil
            let yesterdaySorted = (yesterdayResult ?? []).sorted {
                $0.count == $1.count ? $0.normalizedKeyword < $1.normalizedKeyword : $0.count > $1.count
            }
            var yesterdayRank: [String: Int] = [:]
            for (index, item) in yesterdaySorted.enumerated() {
                yesterdayRank[item.normalizedKeyword] = index + 1
            }

            keywords = todayResult.map { item in
                Keyword(
                    display: item.display,
                    normalized: item.normalizedKeyword,
                    count: item.count,
                    previousRank: yesterdayRank[item.normalizedKeyword]
                )
            }
            hasLoadedRanking = true
            timeoutTask.cancel()
            // 좋아요 서버 장애가 정상적인 제출 랭킹까지 가리지 않도록 분리한다.
            do {
                let likeResults = try await likeCountsToday
                let userLikes: [KeywordLikeRecord]
                if let userID = cachedUserID {
                    userLikes = try await cloudKit.fetchKeywordLikeHistory(userID: userID, dateKey: today, countryCode: countryCode)
                } else {
                    userLikes = []
                }
                guard rankingRequestID == requestID else { return }
                likeCounts = Dictionary(uniqueKeysWithValues: likeResults.map { ($0.normalizedKeyword, $0.count) })
                likedKeywords = Set(userLikes.map(\.normalizedKeyword))
                hasLoadedLikes = true
            } catch {
                guard rankingRequestID == requestID else { return }
                likeLoadFailed = true
            }
        } catch {
            guard rankingRequestID == requestID else { return }
            print("🔴 [CloudKit] 랭킹 조회 실패: \(error)")
            rankingLoadFailed = true
        }
        hasLoadedRanking = true
    }

    func loadHistory() async {
        guard !Self.isScreenshotMode, !isLoadingHistory else { return }
        isLoadingHistory = true
        historyLoadFailed = false
        defer { isLoadingHistory = false }
        do {
            let userID = try await resolveUserID()
            let records = try await cloudKit.fetchSubmissionHistory(userID: userID)
            guard userID == cachedUserID else { return }
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.calendar = Calendar(identifier: .gregorian)
            formatter.timeZone = .current
            formatter.dateFormat = "yyyy-MM-dd"
            personalHistory = records.compactMap { record in
                guard let date = formatter.date(from: record.dateKey) else { return nil }
                let current = Calendar.current.isDateInToday(date) && record.countryCode == countryCode
                    ? rankedKeywords.first { $0.normalized == record.normalizedKeyword } : nil
                return PersonalHistoryEntry(
                    id: "\(record.dateKey)_\(record.countryCode)", date: date, keyword: record.display,
                    rank: current?.rank, likeCount: hasLoadedLikes ? current?.likeCount : nil
                )
            }
        } catch {
            historyLoadFailed = true
        }
    }

    func loadPersonalLikes() async {
        guard !Self.isScreenshotMode, !isLoadingPersonalLikes else { return }
        let requestID = UUID()
        personalLikesRequestID = requestID
        isLoadingPersonalLikes = true
        personalLikesLoadFailed = false
        personalLikeChanges = [:]
        var requestedUserID: String?
        defer {
            if personalLikesRequestID == requestID {
                isLoadingPersonalLikes = false
                personalLikesRequestID = nil
                personalLikeChanges = [:]
            }
        }
        do {
            let userID = try await resolveUserID()
            requestedUserID = userID
            let records = try await cloudKit.fetchAllKeywordLikes(userID: userID)
            guard !Task.isCancelled, personalLikesRequestID == requestID, userID == cachedUserID else { return }
            let entries = records.filter { $0.userID == userID }.compactMap { PersonalLikeEntry(record: $0) }
            personalLikes = PersonalLikeSnapshot.merging(entries, changes: personalLikeChanges)
            hasLoadedPersonalLikes = true
        } catch {
            guard !Task.isCancelled, personalLikesRequestID == requestID,
                  requestedUserID == nil || requestedUserID == cachedUserID else { return }
            personalLikesLoadFailed = true
        }
    }

    /// 계정 변경 알림에서 즉시 개인 데이터를 비우고, 늦게 도착한 이전 계정의 좋아요 응답을 무효화한다.
    func accountDidChange() {
        guard !Self.isScreenshotMode else { return }
        accountGeneration = UUID()
        rankingRequestID = nil
        cachedUserID = nil
        personalHistory = []
        personalLikes = []
        likedKeywords = []
        personalLikeChanges = [:]
        personalLikesRequestID = nil
        isLoadingPersonalLikes = false
        hasLoadedPersonalLikes = false
        personalLikesLoadFailed = false
        lastSubmissionDate = nil
        todaysKeywordDisplay = nil
        todaysKeywordNormalized = nil
        keywords = []
        likeCounts = [:]
        hasLoadedRanking = false
        hasLoadedPreviousRanking = false
        hasLoadedLikes = false
        saveLocalCache()
    }

    enum SubmitResult {
        case success
        case alreadySubmittedToday
        case rejected(reason: String)
        case empty
        case networkError
        case iCloudRequired
    }

    @discardableResult
    func submit(rawKeyword: String) async -> SubmitResult {
        submissionError = nil

        guard !hasSubmittedToday else {
            return .alreadySubmittedToday
        }

        let normalized = KeywordNormalizer.normalize(rawKeyword)
        guard !normalized.isEmpty else {
            return .empty
        }
        guard rawKeyword.trimmingCharacters(in: .whitespacesAndNewlines).count <= 40 else {
            return .rejected(reason: NSLocalizedString("키워드는 40자 이내로 입력해주세요.", comment: "입력 길이 제한"))
        }
        guard !Self.isScreenshotMode else { return .empty }

        if let reason = moderationReject(normalized) {
            submissionError = reason
            return .rejected(reason: reason)
        }

        do {
            let status = try await cloudKit.accountStatus()
            guard status == .available else {
                iCloudUnavailable = true
                submissionError = NSLocalizedString("iCloud 로그인이 필요합니다. 설정 앱에서 iCloud에 로그인해주세요.", comment: "iCloud 로그인 필요 오류")
                return .iCloudRequired
            }
        } catch {
            submissionError = NSLocalizedString("네트워크 상태를 확인할 수 없습니다.", comment: "계정 상태 확인 실패")
            return .networkError
        }

        let dateKey = Self.dateKey(for: Date())
        let display = rawKeyword.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            let userID = try await resolveUserID()
            // 재검증: 다른 기기/재설치 등으로 로컬 캐시가 놓친 기존 제출이 있는지 서버에 다시 확인한다.
            if let existingSubmission = try await cloudKit.submission(userID: userID, dateKey: dateKey) {
                lastSubmissionDate = Date()
                todaysKeywordDisplay = existingSubmission.display
                todaysKeywordNormalized = existingSubmission.normalizedKeyword
                saveLocalCache()
                Task { await loadRanking() }
                return .alreadySubmittedToday
            }

            try await cloudKit.createDailySubmission(
                userID: userID, dateKey: dateKey, countryCode: countryCode,
                display: display, normalized: normalized
            )
            print("🔵 [CloudKit] submit 성공: display=\(display) normalized=\(normalized) country=\(countryCode) dateKey=\(dateKey)")

            lastSubmissionDate = Date()
            todaysKeywordNormalized = normalized
            todaysKeywordDisplay = display
            saveLocalCache()

            Task { await loadRanking() }
            return .success
        } catch {
            print("🔴 [CloudKit] submit 실패: \(error)")
            submissionError = NSLocalizedString("네트워크 오류로 제출하지 못했습니다. 다시 시도해주세요.", comment: "제출 네트워크 오류")
            return .networkError
        }
    }

    /// 매우 단순한 1차 자동 필터. 실제 서비스에서는 금칙어 사전 + 개인정보 패턴 정규식 +
    /// 신고 기반 사후 검토(2단계)를 함께 사용한다.
    private func moderationReject(_ normalized: String) -> String? {
        for pattern in blockedPatterns where normalized.contains(pattern) {
            return NSLocalizedString("부적절한 콘텐츠로 판단되어 제출할 수 없습니다.", comment: "모더레이션 거부 - 부적절한 콘텐츠")
        }
        if normalized.range(of: "^01[0-9]-?\\d{3,4}-?\\d{4}$", options: .regularExpression) != nil {
            return NSLocalizedString("개인정보로 보이는 내용은 제출할 수 없습니다.", comment: "모더레이션 거부 - 개인정보")
        }
        return nil
    }

    // MARK: - 랭킹 계산

    static func rank(_ keywords: [Keyword], likeCounts: [String: Int]) -> [RankedKeyword] {
        let sorted = keywords.sorted { a, b in
            if a.count != b.count { return a.count > b.count }
            return a.normalized < b.normalized
        }
        return sorted.enumerated().map { index, keyword in
            RankedKeyword(
                id: keyword.normalized,
                display: keyword.display,
                normalized: keyword.normalized,
                count: keyword.count,
                likeCount: likeCounts[keyword.normalized] ?? 0,
                rank: index + 1,
                previousRank: keyword.previousRank
            )
        }
    }

    private static func rankByLikes(_ keywords: [Keyword], likeCounts: [String: Int]) -> [RankedKeyword] {
        let sorted = keywords.sorted { a, b in
            let lhs = likeCounts[a.normalized] ?? 0
            let rhs = likeCounts[b.normalized] ?? 0
            if lhs != rhs { return lhs > rhs }
            return a.normalized < b.normalized
        }
        return sorted.enumerated().map { index, keyword in
            RankedKeyword(
                id: keyword.normalized,
                display: keyword.display,
                normalized: keyword.normalized,
                count: keyword.count,
                likeCount: likeCounts[keyword.normalized] ?? 0,
                rank: index + 1,
                previousRank: nil
            )
        }
    }

    private static func dateKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = .current
        return formatter.string(from: date)
    }

    // MARK: - 로컬 캐시 (오프라인 우선 렌더링 + 빠른 재실행용, 진실의 원천은 CloudKit)

    private func loadLocalCache() {
        lastSubmissionDate = defaults.object(forKey: lastSubmissionKey) as? Date
        todaysKeywordNormalized = defaults.string(forKey: todaysKeywordNormalizedKey)
        todaysKeywordDisplay = defaults.string(forKey: todaysKeywordDisplayKey)
    }

    private func defaultLikeCounts() -> [String: Int] {
        [
            "ai agents": 41,
            "climate summit": 24,
            "world cup": 17,
            "electric vehicles": 19,
            "remote work": 12,
            "bitcoin": 14,
            "space exploration": 9,
            "streaming releases": 8,
            "travel deals": 7,
            "fitness challenge": 11,
            "아이유 신곡": 31,
            "폭염 특보": 22,
            "환율 전망": 16,
            "전기차 보조금": 13,
            "다이어트 챌린지": 27,
            "월드컵 예선": 11,
            "재택근무": 15,
            "비트코인": 10,
            "여름 휴가지": 7,
            "가을 신상": 6
        ]
    }

    private func seedHistoryData() {
        let now = Date()
        let calendar = TrendWindow(period: .month, anchor: now).calendar
        let names: [String]
        switch Self.screenshotLocale {
        case "en": names = ["AI Agents", "Fitness Challenge", "Travel", "Coffee", "Music"]
        case "ja": names = ["生成AI", "ランニング", "旅行", "コーヒー", "音楽"]
        default: names = ["AI 에이전트", "러닝", "여행", "커피", "음악"]
        }
        personalHistory = [
            PersonalHistoryEntry(id: "h1", date: calendar.date(byAdding: .day, value: -6, to: now) ?? now, keyword: names[0], rank: nil, likeCount: nil),
            PersonalHistoryEntry(id: "h2", date: calendar.date(byAdding: .day, value: -4, to: now) ?? now, keyword: names[1], rank: nil, likeCount: nil),
            PersonalHistoryEntry(id: "h3", date: calendar.date(byAdding: .day, value: -2, to: now) ?? now, keyword: names[2], rank: nil, likeCount: nil),
            PersonalHistoryEntry(id: "h4", date: now, keyword: todaysKeywordDisplay ?? "AI 에이전트", rank: 5, likeCount: 12),
            PersonalHistoryEntry(id: "h5", date: calendar.date(byAdding: .month, value: -1, to: now) ?? now, keyword: names[3], rank: nil, likeCount: nil),
            PersonalHistoryEntry(id: "h6", date: calendar.date(byAdding: .year, value: -1, to: now) ?? now, keyword: names[2], rank: nil, likeCount: nil)
        ]
        personalLikes = [-1, -4, -35, -370].enumerated().compactMap { index, offset in
            let date = calendar.date(byAdding: .day, value: offset, to: now) ?? now
            return PersonalLikeEntry(record: KeywordLikeRecord(
                userID: "preview", normalizedKeyword: KeywordNormalizer.normalize(names[index]), display: names[index],
                dateKey: Self.dateKey(for: date), countryCode: index == 2 ? "JP" : countryCode, likedAt: date
            ))
        }
        hasLoadedPersonalLikes = true
    }

    private func saveLocalCache() {
        defaults.set(lastSubmissionDate, forKey: lastSubmissionKey)
        defaults.set(todaysKeywordNormalized, forKey: todaysKeywordNormalizedKey)
        defaults.set(todaysKeywordDisplay, forKey: todaysKeywordDisplayKey)
    }

    // MARK: - 스크린샷용 더미 데이터

    /// (표시 텍스트, 누적 카운트, 어제 순위) — 카운트는 내림차순으로 정렬돼 있어야 의도한 순위가 나온다.
    private func loadScreenshotDummyData() {
        let dummy: [(display: String, count: Int, previousRank: Int?)]
        let selectedKeyword: String
        switch Self.screenshotLocale {
        case "en":
            dummy = [
                ("AI Agents", 8924, 2),
                ("Climate Summit", 7810, 1),
                ("World Cup", 6952, 5),
                ("Electric Vehicles", 5831, 3),
                ("Remote Work", 4976, 7),
                ("Bitcoin", 4215, 4),
                ("Space Exploration", 3840, nil),
                ("Streaming Releases", 3267, 6),
                ("Travel Deals", 2781, 10),
                ("Fitness Challenge", 2349, 8),
            ]
            selectedKeyword = "AI Agents"
        case "ja":
            dummy = [
                ("大谷翔平", 7248, 2),
                ("台風情報", 6812, 1),
                ("新米価格", 5937, 5),
                ("秋アニメ", 5264, 3),
                ("生成AI", 4781, 7),
                ("プロ野球", 4119, 4),
                ("紅葉スポット", 3652, nil),
                ("ふるさと納税", 3186, 6),
                ("円相場", 2740, 10),
                ("防災グッズ", 2295, 8),
            ]
            selectedKeyword = "生成AI"
        default:
            dummy = [
                ("아이유 신곡", 2453, 1),
                ("폭염 특보", 2108, 4),
                ("환율 전망", 1876, 2),
                ("전기차 보조금", 1532, nil),
                ("다이어트 챌린지", 1290, 3),
                ("월드컵 예선", 1104, 7),
                ("재택근무", 980, 6),
                ("비트코인", 845, nil),
                ("여름 휴가지", 712, 9),
                ("가을 신상", 603, 8),
            ]
            selectedKeyword = "다이어트 챌린지"
        }
        keywords = dummy.map { item in
            Keyword(
                display: item.display,
                normalized: KeywordNormalizer.normalize(item.display),
                count: item.count,
                previousRank: item.previousRank
            )
        }
        todaysKeywordDisplay = selectedKeyword
        todaysKeywordNormalized = KeywordNormalizer.normalize(selectedKeyword)
        lastSubmissionDate = Date()
        hasLoadedRanking = true
        hasLoadedPreviousRanking = true
    }
}
