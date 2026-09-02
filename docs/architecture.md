# 아키텍처

## 1. 개요

WAVY는 SwiftUI 클라이언트가 CloudKit Public Database를 직접 읽고 쓰는 구조다. 별도 API 서버는 없다. `KeywordStore`가 화면 상태와 비즈니스 규칙을 소유하고, `CloudKitService`가 CloudKit 입출력을 담당한다.

```mermaid
flowchart LR
    UI[SwiftUI Views] --> Store[KeywordStore]
    Store --> Cache[UserDefaults]
    Store --> Service[CloudKitService]
    Service --> PublicDB[(CloudKit Public DB)]
    UI --> Ads[Google Mobile Ads SDK]
    App[TrendApp] --> ATT[App Tracking Transparency]
```

## 2. 구성 요소

| 파일 | 책임 |
| --- | --- |
| `TrendApp.swift` | 앱 진입점, `KeywordStore` 생성, Mobile Ads 초기화, ATT 요청 |
| `ContentView.swift` | 오늘 제출 여부에 따라 입력 화면 또는 순위 화면 선택 |
| `TodayInputView.swift` | 키워드 입력, 제출 진행 상태, 사용자 오류 표시 |
| `RankingView.swift` | 내 키워드 카드, 전체 순위, 전일 대비 변동, 새로고침, 광고 배치 |
| `KeywordStore.swift` | 제출 규칙, 필터, 로컬 캐시, CloudKit 동기화, 순위 계산 |
| `CloudKitService.swift` | 계정 상태, 사용자 ID, 레코드 조회·저장, 집계 충돌 재시도 |
| `Models.swift` | 키워드 및 표시용 순위 모델, 키워드 정규화 |
| `BannerAdView.swift` | Google Mobile Ads 적응형 배너의 SwiftUI 브리지 |
| `WavyColors.swift` | 앱 색상 토큰 |
| `WaveRipple.swift` | 신규 진입 표시 애니메이션 |

## 3. 상태 흐름

`KeywordStore`는 `@MainActor`의 `ObservableObject`다. UI가 관찰하는 주요 상태는 다음과 같다.

| 상태 | 의미 |
| --- | --- |
| `keywords` | 오늘 집계와 어제 순위를 결합한 키워드 목록 |
| `lastSubmissionDate` | 로컬에 캐시한 마지막 제출 시각 |
| `todaysKeywordDisplay` | 오늘 제출한 원본 표시 문자열 |
| `todaysKeywordNormalized` | 오늘 제출한 정규화 문자열 |
| `submissionError` | 최근 제출 오류 메시지 |
| `isLoading` | CloudKit 새로고침 진행 여부 |
| `iCloudUnavailable` | iCloud 계정 사용 불가 여부 |

앱 시작 시 로컬 캐시로 화면을 먼저 결정한 후 CloudKit의 `DailySubmission` 존재 여부로 보정한다. 네트워크 조회가 실패하면 로컬 캐시를 유지한다.

## 4. 제출 시퀀스

```mermaid
sequenceDiagram
    participant User
    participant View as TodayInputView
    participant Store as KeywordStore
    participant CK as CloudKitService
    participant DB as CloudKit Public DB

    User->>View: 키워드 제출
    View->>Store: submit(rawKeyword)
    Store->>Store: 정규화 및 필터 검사
    Store->>CK: accountStatus()
    CK->>DB: 계정 상태 조회
    Store->>CK: hasSubmission(userID, dateKey)
    CK->>DB: DailySubmission 조회
    Store->>CK: createDailySubmission(...)
    CK->>DB: 제출 레코드 저장
    Store->>CK: incrementKeywordCount(...)
    CK->>DB: 집계 레코드 저장
    Store->>Store: 로컬 캐시 갱신
    Store->>CK: 오늘/어제 집계 조회
    Store-->>View: success
```

`DailySubmission`의 레코드 ID는 `sub_{userID}_{yyyy-MM-dd}` 형식으로 결정된다. 같은 사용자가 같은 날 다시 생성하면 기존 레코드와 충돌하므로 클라이언트 캐시가 없어도 중복 제출을 감지할 수 있다.

## 5. 집계와 순위

집계 레코드 ID는 다음 입력을 사용한다.

```text
kw_{countryCode}_{yyyy-MM-dd}_{SHA256(normalizedKeyword)의 앞 24자리}
```

`KeywordCount` 증가는 최신 레코드를 읽고 `count + 1`을 저장한다. CloudKit의 `serverRecordChanged` 충돌이 발생하면 최대 5회까지 다시 읽고 저장한다.

순위 계산 규칙은 다음과 같다.

1. `count`가 큰 키워드를 먼저 배치한다.
2. 제출 수가 같으면 `normalizedKeyword`의 사전순으로 배치한다.
3. 어제 목록도 같은 방식으로 정렬해 이전 순위를 만든다.
4. 오늘 순위와 이전 순위의 차이로 상승, 하락, 유지, 신규를 결정한다.

CloudKit 쿼리는 오늘과 어제 각각 최대 200건을 가져오며 반환 커서를 이어서 조회하지 않는다.

## 6. 정규화

정규화 순서는 다음과 같다.

1. 앞뒤 공백과 줄바꿈 제거
2. 연속된 모든 공백 문자를 일반 공백 하나로 축소
3. Unicode NFC 적용
4. 소문자 변환

원본에서 앞뒤 공백만 제거한 문자열은 화면 표시용으로 보존한다. 유사어, 철자 변형, 복수형은 합치지 않는다.

## 7. 일자와 국가

- 일자 키는 Gregorian calendar와 사용자의 현재 시간대로 만든 `yyyy-MM-dd`다.
- 국가 코드는 앱 시작 시 `Locale.current.region.identifier`에서 가져온다.
- 지역 값을 얻지 못하면 `KR`을 사용한다.

따라서 시간대 또는 기기 지역을 바꾸면 제출 경계와 조회 대상 국가가 달라질 수 있다.

## 8. 오류 처리

- iCloud 미로그인: 입력 화면에 로그인 필요 오류 표시
- 계정 상태 조회 실패: 네트워크 상태 오류 표시
- 제출 또는 집계 저장 실패: 일반 네트워크 오류 표시
- 순위 조회 실패: 기존 순위를 유지
- 서버 제출 여부 확인 실패: 로컬 제출 캐시를 유지

현재 `DailySubmission` 저장과 `KeywordCount` 증가는 하나의 원자적 작업이 아니다. 첫 저장 후 두 번째 저장이 실패하면 제출권은 소비됐지만 집계가 증가하지 않는 부분 실패가 생길 수 있다.

## 9. 보안 경계

앱에는 신뢰할 수 있는 별도 서버가 없다. 일일 제한, 콘텐츠 필터, 국가·날짜 계산이 클라이언트 코드에 있으므로 변조된 클라이언트에 대한 강한 보안 경계가 되지 못한다. CloudKit Security Roles와 운영 모니터링을 최소 권한으로 설정하고, 조작 방지가 중요한 단계에서는 서버 측 검증 구조로 이전해야 한다.
