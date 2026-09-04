# CloudKit 설정

## 1. 컨테이너

현재 앱은 다음 컨테이너의 Public Database를 사용한다.

```text
iCloud.com.trend.app.Trend
```

컨테이너 식별자는 아래 위치가 모두 일치해야 한다.

- `TrendApp/project.yml`의 entitlements
- `TrendApp/Trend.entitlements`
- `TrendApp/Sources/CloudKitService.swift`
- Apple Developer의 App ID 및 iCloud container 연결

## 2. 데이터 모델

### DailySubmission

사용자의 원본 제출 기록이며 하루 한 번 제한을 검증하고 국가별 랭킹의 데이터 원본이 된다.

| 필드 | CloudKit 타입 | 용도 |
| --- | --- | --- |
| Record ID | Record ID | `sub_{userID}_{dateKey}` |
| `userID` | String | iCloud 사용자 레코드 ID |
| `dateKey` | String | 사용자의 현지 날짜, `yyyy-MM-dd` |
| `countryCode` | String | 기기 지역의 ISO 국가 코드 |
| `keyword` | String | 표시용 키워드 |
| `normalizedKeyword` | String | 집계용 정규화 키워드 |

### KeywordCount (legacy)

이전 클라이언트가 사용하던 공유 집계 레코드다. build 11부터는 읽거나 쓰지 않고, `DailySubmission`을 앱에서 집계한다. 구버전 사용자가 남아 있는 동안에는 Production에서 삭제하지 않는다.

| 필드 | CloudKit 타입 | 용도 |
| --- | --- | --- |
| Record ID | Record ID | 국가·날짜·키워드 해시로 만든 결정적 ID |
| `countryCode` | String | 국가별 조회 조건 |
| `dateKey` | String | 일별 조회 조건 |
| `keyword` | String | 화면에 표시할 최근 제출 표기 |
| `normalizedKeyword` | String | 논리적 키워드 식별자 |
| `count` | Int(64) | 제출 누적 수 |
| `updatedAt` | Date/Time | 마지막 집계 변경 시각 |

## 3. 인덱스

`fetchKeywordCounts`는 다음 조건으로 `DailySubmission`을 조회한 뒤 키워드별로 집계한다.

```text
countryCode == {현재 국가} AND dateKey == {조회 날짜}
```

CloudKit Dashboard의 Development와 Production 스키마에서 `DailySubmission.countryCode`와 `DailySubmission.dateKey`를 Queryable로 설정해야 한다. 설정되지 않으면 순위 조회 쿼리가 실패한다.

`DailySubmission`은 하루 제출 여부 확인에는 Record ID를, 랭킹 조회에는 국가·날짜 인덱스를 사용한다.

## 4. 개발 환경 설정

1. Apple Developer에서 앱의 Bundle ID에 iCloud capability를 활성화한다.
2. `iCloud.com.trend.app.Trend` 컨테이너를 연결한다.
3. Xcode의 Signing & Capabilities에서 iCloud와 CloudKit을 활성화한다.
4. 앱을 개발 환경에서 실행하고 테스트 제출로 레코드 타입을 만든다.
5. CloudKit Dashboard에서 필드 타입과 Queryable 인덱스를 확인한다.
6. iCloud 로그인 실기기에서 제출, 중복 차단, 순위 조회를 검증한다.

## 5. Production 배포

TestFlight 또는 App Store 빌드가 사용하는 Production 환경에는 Development 스키마가 자동 반영되지 않는다.

1. CloudKit Dashboard에서 올바른 컨테이너를 선택한다.
2. Development 스키마의 레코드 타입과 인덱스를 검토한다.
3. `Deploy Schema Changes`로 Production에 배포한다.
4. Production Security Roles를 검토한다.
5. 새로 설치한 TestFlight 빌드에서 iCloud 로그인 후 신규 사용자 제출과 국가별 순위 조회를 확인한다.

스키마 배포는 되돌리기 어렵고 Production 필드 삭제에는 제약이 있으므로 배포 전에 타입과 이름을 확인한다.

## 6. 동작 확인

정상 제출 후 Public Database에서 다음을 확인한다.

- 동일한 날짜에 해당 사용자의 `DailySubmission`이 1개 존재한다.
- 국가와 날짜가 같은 `DailySubmission`이 모두 조회된다.
- 오늘과 어제의 `DailySubmission` 쿼리가 모두 성공하고, 정규화 키워드별 제출 수가 올바르게 집계된다.
- 같은 사용자의 두 번째 제출이 새 레코드를 만들지 않는다.

## 7. 운영상 주의

- Public Database는 다른 사용자에게 집계 데이터가 보이는 공간이다. 민감한 정보를 저장하지 않는다.
- 앱의 사용자 ID는 해시 처리되지 않은 CloudKit 사용자 레코드 ID로 `DailySubmission`에 저장된다.
- 클라이언트가 원본 제출을 직접 생성하므로 변조된 앱이 임의 키워드를 제출하는 것을 완전히 막을 수 없다.
- `DailySubmission` 조회는 200건 제한이며 CloudKit cursor를 처리하지 않는다.
- 장기 운영 전에는 백업, 비정상 증가 탐지, 삭제 요청 처리 절차를 별도로 마련한다.

## 8. 문제 해결

### 순위가 비어 있음

- `countryCode`와 `dateKey` 값이 기대한 값인지 확인한다.
- `DailySubmission.countryCode`와 `DailySubmission.dateKey`가 Queryable인지 확인한다.
- 현재 기기 지역이 다른 국가로 설정되지 않았는지 확인한다.
- Development와 Production 환경을 혼동하지 않았는지 확인한다.

### 제출 시 iCloud 오류

- 기기가 iCloud에 로그인되어 있는지 확인한다.
- Bundle ID, entitlements, 컨테이너 연결을 확인한다.
- 현재 provisioning profile에 iCloud capability가 포함되어 있는지 확인한다.

### 집계가 간헐적으로 누락됨

- 해당 국가·날짜의 `DailySubmission`이 모두 조회됐는지 확인한다.
- 200건 한도와 cursor 미처리로 일부 제출이 빠지지 않았는지 확인한다.
