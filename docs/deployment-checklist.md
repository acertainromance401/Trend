# 배포 전 최종 체크리스트 (Pre-Deployment Checklist)

마지막 단계에서 Apple Developer 계정과 CloudKit 대시보드에서 처리해야 할 항목을 단계별로 정리했습니다.

---

## 1. CloudKit Dashboard 설정

### 1.1 컨테이너 확인
- URL: https://icloud.developer.apple.com/dashboard/
- 계약: com.trend.app.Trend
- Container ID: iCloud.com.trend.app.Trend
- Database: Public

### 1.2 Record Type 생성: `DailySubmission`

CloudKit Dashboard → 스키마 → 새 record type 추가

| 필드명 | 타입 | Queryable | 필수 | 기본값 |
| --- | --- | --- | --- | --- |
| `userID` | String | ✅ | ✅ | - |
| `dateKey` | String | ✅ | ✅ | - |
| `countryCode` | String | ✅ | ✅ | - |
| `keyword` | String | ❌ | ✅ | - |
| `normalizedKeyword` | String | ✅ | ✅ | - |

**Record Name Format**: `sub_{userID}_{dateKey}`

**Queryable 인덱스**: 
- `countryCode` + `dateKey` (복합 인덱스 권장)
- `userID` + `dateKey` (개별 체크용)

### 1.3 Record Type 생성: `KeywordLike`

CloudKit Dashboard → 스키마 → 새 record type 추가

| 필드명 | 타입 | Queryable | 필수 | 기본값 |
| --- | --- | --- | --- | --- |
| `userID` | String | ✅ | ✅ | - |
| `dateKey` | String | ✅ | ✅ | - |
| `countryCode` | String | ✅ | ✅ | - |
| `keyword` | String | ❌ | ✅ | - |
| `normalizedKeyword` | String | ✅ | ✅ | - |
| `likedAt` | DateTime | ❌ | ✅ | - |

**Record Name Format**: `like_{userID}_{dateKey}_{safe_normalized_keyword}`

**Queryable 인덱스**:
- `countryCode` + `dateKey` (좋아요 집계용)
- `userID` (사용자 히스토리용)

### 1.4 Security Roles 확인

CloudKit Dashboard → 보안 → Public Database

모든 사용자가 다음을 수행 가능:
- ✅ DailySubmission: 생성(자신의 레코드만) + 읽기(쿼리)
- ✅ KeywordLike: 생성 + 읽기(쿼리)

권장 설정:
```
DailySubmission:
- Create: Allow (signed in only)
- Read: Allow (all users)
- Update: Deny
- Delete: Deny

KeywordLike:
- Create: Allow (signed in only)
- Read: Allow (all users)
- Update: Deny
- Delete: Deny
```

### 1.5 Production 배포

- [ ] Development 스키마를 확인한 후, **Production**으로 배포
- [ ] Production 환경에서 쿼리 테스트 (TestFlight 빌드 사용)

---

## 2. App Store Connect 설정

### 2.1 앱 정보 (App Information)

URL: https://appstoreconnect.apple.com/

| 항목 | 값 | 입력 위치 |
| --- | --- | --- |
| 앱 이름 | WAVY-Today's Wave | App > App Information > Name |
| 부제 | Today's one-word trend | App > App Information > Subtitle |
| 번들 ID | com.trend.app.Trend | 자동 연결 |
| SKU | com.trend.app.Trend | App > App Information > SKU |
| 카테고리 | Social Networking | App > App Information > Primary Category |
| 보조 카테고리 | Lifestyle | App > App Information > Secondary Category |

### 2.2 앱 개인정보 (App Privacy)

URL: App Store Connect > App > App Privacy

아래 표대로 답변:

| 데이터 타입 | 수집? | 목적 | 사용자 연결? | 추적? |
| --- | --- | --- | --- | --- |
| User ID (iCloud) | 예 | 앱 기능 | 예 | 아니오 |
| 기타 사용자 콘텐츠 (키워드) | 예 | 앱 기능 | 예 | 아니오 |
| 기기 ID | 예 | 타사 광고 | 예 | 예* |
| 광고 데이터 | 예 | 타사 광고 | 예 | 아니오 |
| 성능 데이터 | 예 | 분석 | 아니오 | 아니오 |

*기기 ID는 AdMob에서 추적 목적으로 사용되므로 "예"로 표기

**중요**: "Data Used to Track You" = **YES** (ATT 프롬프트가 이미 구현되어 있음)

### 2.3 연령 등급 (Age Rating)

App > App Information > Age Rating

| 질문 | 답변 |
| --- | --- |
| Cartoon or Fantasy Violence | None |
| Realistic Violence | None |
| ... (기타 모두 None) | None |
| **User-Generated Content** | **YES** |
| Contests | No |
| Messaging | No |

→ 최종 등급: 자동 산정 (보통 4+ ~ 12+)

### 2.4 심사 정보 (App Review Information)

App > App Review Information

**Notes** (필수 입력):

```
This submission uses version 1.0.0, build 11.

Core interactions:
- Requires iCloud sign-in (automatic)
- Submit one keyword per day via text input
- View real-time rankings by country and date
- Like/unlike keywords with local state + CloudKit sync
- Pull-to-refresh to reload latest submission and ranking data

Features:
- Ranking shows daily aggregated submissions (cloudKit Public Database)
- Like counts displayed in separate tab
- Personal and trend history views
- 10-language support (Korean, English, Japanese, Chinese, Spanish, French, German, Portuguese, Russian, Arabic)
- Google AdMob banner ads on ranking screen (requires ATT consent, which is implemented)
- Moderation: basic phone number and blocklist pattern filters

Data privacy:
- No user profiles, messaging, or direct user contact
- Submissions are anonymous (identified only by iCloud account for "one per day" enforcement)
- CloudKit Public Database stores submissions; local UserDefaults caches latest state
- App deletion does not delete CloudKit records (user must request deletion)

Testing instructions:
- Install on signed-in iCloud device
- Enter any keyword and tap Submit
- Ranking auto-loads after successful submission
- Like button on each keyword card, separate Like ranking tab available
- Pull-to-refresh on ranking screen
- Test offline state and re-sync on network recovery
```

### 2.5 URL 및 연락처

App > App Information > URLs and Contacts

| 항목 | 값 |
| --- | --- |
| 개인정보처리방침 URL | `https://acertainromance401.github.io/Trend/privacy-policy.html` |
| 지원 URL | `https://github.com/acertainromance401/Trend/issues` |
| 마케팅 URL | (선택사항 - 비워둠) |
| 지원 이메일 | acertainromance401@gmail.com |

### 2.6 EU DSA (Digital Services Act) Trader 상태

App > Business (또는 제약/세금 섹션)

**질문**: "Are you a trader according to the EU Digital Services Act (DSA)?"

**답변**: **No, I am not a trader**

(개인 개발자, 사업자등록 없음)

---

## 3. 빌드 및 TestFlight 준비

### 3.1 최종 빌드 번호 확인

현재 상태:
- MARKETING_VERSION: `1.0.0`
- CURRENT_PROJECT_VERSION: `11`

필요시 업데이트:
```bash
cd /Users/acertainromance401/Developer/Trend/TrendApp
# project.yml에서 CURRENT_PROJECT_VERSION을 필요시 증가
# (TestFlight 재제출마다 증가 필수)
```

### 3.2 Release 구성 빌드

```bash
cd /Users/acertainromance401/Developer/Trend
xcodebuild -project TrendApp/Trend.xcodeproj -scheme Trend \
  -configuration Release -destination generic/platform=iOS \
  -archivePath /tmp/Trend.xcarchive archive
```

### 3.3 TestFlight 업로드

Xcode 또는 Transporter:
```bash
xcodebuild -exportArchive \
  -archivePath /tmp/Trend.xcarchive \
  -exportOptionsPlist ExportOptions.app-store-connect.plist \
  -exportPath /tmp/Trend.ipa
```

Upload via App Store Connect or Transporter app.

---

## 4. 최종 확인 체크리스트

### 코드 및 설정
- [ ] `project.yml` 버전 확인 (MARKETING_VERSION: 1.0.0, CURRENT_PROJECT_VERSION: 11)
- [ ] `Info.plist` 모든 필수 항목 확인 (localizations, privacy descriptions, AdMob ID)
- [ ] `Trend.entitlements` CloudKit container ID 확인
- [ ] Debug args (`-uiScreenshotMode`) 제거 확인
- [ ] 모든 로컬라이제이션 파일 (`.lproj/Localizable.strings`) 최신 상태 확인

### CloudKit
- [ ] DailySubmission record type 생성 및 Queryable 필드 설정
- [ ] KeywordLike record type 생성 및 Queryable 필드 설정
- [ ] Public Database 권한 설정 (read: all users, write: signed in only)
- [ ] Production 환경에 배포 (Development에서 테스트 후)
- [ ] TestFlight로 제출 후 Production CloudKit 쿼리 테스트

### App Store Connect
- [ ] 앱 정보 (이름, 부제, 카테고리) 입력
- [ ] 개인정보 설문 완료 (Privacy Label)
- [ ] 연령 등급 설문 완료 (UGC = YES)
- [ ] 심사 정보/Notes 입력
- [ ] URL 및 연락처 입력
- [ ] EU DSA Trader 상태 선택
- [ ] 스크린샷 업로드 (한국어 + 영어 권장)
- [ ] 설명 및 키워드 입력 (다국어)

### 빌드 및 배포
- [ ] Release 구성 빌드 성공
- [ ] Archive 생성 성공
- [ ] TestFlight 업로드 성공
- [ ] 실제 기기에서 TestFlight 앱 설치 및 기본 동작 확인
- [ ] CloudKit Production 쓰기/읽기 확인
- [ ] ATT 프롬프트 노출 확인
- [ ] 여러 언어에서 UI 확인 (한국어, 영어, 일본어 최소)

---

## 5. 제출 순서

1. CloudKit Dashboard에서 schema 설정 완료 (DailySubmission, KeywordLike)
2. Release 빌드 생성
3. TestFlight 업로드
4. App Store Connect에서 모든 메타데이터 입력
5. TestFlight에서 실제 제출/좋아요/랭킹 기능 확인
6. CloudKit Production 환경에서 쿼리 검증
7. App Store 심사 제출

---

## 6. CloudKit Production 환경에서 테스트할 항목

TestFlight 빌드로 다음을 확인:

- [ ] **제출 기능**: 키워드 입력 후 Submit → CloudKit에 DailySubmission 저장됨
- [ ] **랭킹 조회**: 랭킹 화면에서 오늘 제출 기록 표시 + 국가별 실시간 랭킹 로드
- [ ] **좋아요 토글**: 키워드 카드에서 좋아요 클릭 → CloudKit KeywordLike 저장
- [ ] **어제 대비 순위 변동**: previousRank 계산 정확성 확인
- [ ] **오프라인 상태**: 네트워크 끊김 후 앱 재실행 → 로컬 캐시로 복구
- [ ] **중복 제출 차단**: 같은 날 다시 submit 시도 → 이미 제출됨 메시지
- [ ] **여러 기기**: 다른 기기에서 로그인 후 같은 사용자 ID로 제출 제한 동작 확인

---

## 7. 심사 후 즉시 확인사항

앱이 심사 승인되고 App Store에 노출되면:

- [ ] App Store 제품 페이지 정상 로드
- [ ] 개인정보처리방침 링크 정상 작동
- [ ] 지원 URL (GitHub Issues) 정상 작동
- [ ] 실제 사용자 제출 기록 CloudKit에 저장됨
- [ ] 여러 사용자의 제출이 국가별/시간별로 집계되어 랭킹에 반영됨
