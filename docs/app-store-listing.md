# App Store Connect 등록 정보 (전 세계 배포 기준)

> **2026-09-09 텍스트 원격 저장 완료.** 영어(미국)·한국어·일본어 설명/프로모션 텍스트/키워드/부제와 공통 심사 메모를 App Store Connect에 저장하고 서버 재조회로 확인했다. 정확한 저장값은 [app-store-metadata-20260909.json](app-store-metadata-20260909.json), 최신 배포 상태는 [deployment-status-20260909.md](deployment-status-20260909.md)를 따른다. 빌드·스크린샷 교체는 사용자가 담당하며 심사 제출·회신은 실행하지 않았다. 아래 빌드 12 검증 기록은 당시의 기술 점검 자료다.

앱 이름은 "WAVY"가 단독으로는 이미 사용 중이라 App Store Connect에서 거부되었으나,
**"WAVY-Today's Wave"**로 확정하여 등록합니다. (앱 내부 `CFBundleDisplayName`은 "WAVY" 그대로 유지 — App Store 상 이름과 홈 화면 표시 이름은 서로 독립적이라 문제 없음)

---

## 1. 가격 및 배포 (Pricing and Availability)

| 항목 | 값 |
| --- | --- |
| 가격 (Price) | 무료 (Free) |
| 배포 국가/지역 | 전체 국가 (모든 App Store 지역에서 사용 가능하도록 전체 선택) |
| 사전 주문 | 사용 안 함 |

## 2. 기본 정보 (App Information)

| 항목 | 값 |
| --- | --- |
| 앱 이름 (Name, 30자 이내) | WAVY-Today's Wave |
| 영어 부제 (Subtitle, 저장 완료) | Daily interests & saved words |
| 기본 언어 (Primary Language) | English (U.S.) |
| 카테고리 (Primary Category) | Social Networking |
| 카테고리 (Secondary Category, 선택) | Lifestyle |
| Copyright | 점검 시 원격 값: 2026 MardyBum. 권리자 표기는 소유자가 최종 확인 |
| SKU | `com.trend.app.Trend` |
| 번들 ID | com.trend.app.Trend |

## 3. 연락처 / URL (App Review 및 지원 정보 공통)

| 항목 | 값 |
| --- | --- |
| 개인정보처리방침 URL (Privacy Policy URL) | `https://acertainromance401.github.io/Trend/privacy-policy.html` |
| 지원 URL (Support URL) | `https://github.com/acertainromance401/Trend/issues` |
| 마케팅 URL (Marketing URL, 선택) | 비워둠 |
| 지원 연락처 이메일 | `acertainromance401@gmail.com` |
| App Review 담당자 연락처 (이름/전화/이메일) | JaeHyun Lim / (본인 전화번호 입력) / `acertainromance401@gmail.com` |

## 4. App Review 정보 — 실제 저장한 Notes

[app-store-metadata-20260909.json](app-store-metadata-20260909.json)의 `reviewNotes`가 원격에 저장된 정확한 영어 문안이다(2,882자). 별도 회신 메시지를 발송한 것은 아니다.

- 이전 4.2 피드백에 대응하는 지역 히스토리·개인 입력 기록·좋아요 컬렉션의 용도를 설명한다.
- iCloud 로그인/네트워크 준비 → 오늘 입력 → 랭킹 좋아요 → 내 기록 검색·기간 탐색 → 지역 히스토리·그래프 확인 순서다.
- 하루 한 번 입력 제한, 지역·날짜 기준 집계, 입력 횟수와 좋아요의 구분, 신규 계정의 빈 기록을 안내한다.
- UMP 정보 갱신·필수 양식·필요할 때의 Ad Privacy Settings 진입점·광고 요청 허용 상태와 ATT의 차이를 설명한다. 광고 동의를 앱 기본 기능 이용 조건으로 두지 않는다.
- 공개 키워드와 iCloud 계정 연결 식별자를 완전 익명이라고 쓰지 않으며, 지원 링크를 신고·사용자 차단 기능으로 포장하지 않는다.
- 특정 빌드의 업로드/선택/재제출 완료나 4.2 충족을 단정하지 않았다. 심사 메모와 실제 제출할 최신 빌드의 일치는 최종 제출 전 확인한다.

## 5. 앱 개인정보 보호 (App Privacy / Nutrition Label) 체크리스트

아래 표는 내보낸 빌드 12의 앱 및 Google Mobile Ads 매니페스트를 대조한 **검토 초안**이다. App Privacy 답변은 실제 광고 설정·데이터 처리까지 확인해 소유자가 확정해야 하며, 매니페스트만으로 자동 확정되지 않는다. 원격 설문은 이번 작업에서 변경하지 않았다.

| 데이터 유형 | 수집 여부 | 용도 | 사용자 연결 / 추적 |
| --- | --- | --- | --- |
| 기기 ID (Device ID / Advertising ID) | 수집함 | 타사 광고, 개발자 광고, 분석 | 사용자 연결: 예 / 추적: 예 — AdMob |
| 대략적인 위치 (Coarse Location, IP 기반) | 수집함 | 타사 광고, 개발자 광고, 분석 | 사용자 연결: 예 / 추적: 아니요 — AdMob |
| 광고 데이터 (Advertising Data) | 수집함 | 타사 광고, 개발자 광고, 분석 | 사용자 연결: 예 / 추적: 아니요 — AdMob |
| 제품 상호작용 (Product Interaction) | 수집함 | 타사 광고, 개발자 광고, 분석 | 사용자 연결: 예 / 추적: 아니요 — AdMob |
| 충돌 데이터 (Crash Data) | 수집함 | 분석 | 사용자 연결: 아니요 / 추적: 아니요 — AdMob |
| 성능 데이터 (Performance Data) | 수집함 | 타사 광고, 개발자 광고, 분석 | 사용자 연결: 아니요 / 추적: 아니요 — AdMob |
| 기타 진단 데이터 (Other Diagnostic Data) | 수집함 | 타사 광고, 개발자 광고, 분석 | 사용자 연결: 아니요 / 추적: 아니요 — AdMob |
| 사용자 ID (User ID, iCloud 계정 연결 식별자) | 수집함 | 앱 기능 — 일일 제출 제한, 본인 제출·좋아요 기록 조회 | 사용자 연결: 예 / 추적: 아니요 |
| 기타 사용자 콘텐츠 (제출·좋아요한 키워드 및 날짜·지역·좋아요 시각) | 수집함 | 앱 기능 — 집계·개인 기록 | 사용자 연결: 예 / 추적: 아니요 |
| 정확한 위치, 연락처, 결제 정보 등 | 수집 안 함 | - | - |

- 광고 SDK는 Device ID의 추적 이용을 선언한다. ATT 프롬프트 구현만으로 지역별 동의나 App Privacy 검토가 완료되는 것은 아니다.
- CloudKit ID는 계정에 연결되는 식별자다. 앱이 실명·이메일을 직접 제공받지 않는다는 사실과 완전한 익명성은 다르다.
- 앱 루트에는 앱이 직접 다루는 User ID·Other User Content를 선언하고, 광고 데이터 선언은 SDK 매니페스트와 함께 검토한다. 과거 문서의 루트 `NSPrivacyTracking=false`/Device ID 충돌 설명은 현재 파일과 일치하지 않는다. SDK 선언을 루트에 중복 추가하지 않는다.

## 6. 연령 등급 (Age Rating) — 설문 답변표

자유 입력 키워드를 다른 사용자에게 공개하므로 **User-Generated Content는 Yes**다. 다른 콘텐츠 항목을 일괄 None으로 답하거나 4+/12+를 예상해 확정하지 않는다. 실제 허용 콘텐츠, 필터, 신고·운영 체계와 최신 설문 정의를 검토한 뒤 App Store Connect가 산정하는 등급을 확인한다. 연령 등급을 높이는 것만으로 Guideline 1.2의 요구를 대신할 수 없다.

## 6.5 EU 디지털서비스법(DSA) — Trader 상태 신고

EU 배포 전 소유자가 실제 활동과 Apple의 공식 안내를 기준으로 신고 상태를 확인해야 한다. **개인 계정이거나 사업자등록이 없다는 이유만으로 Not a trader를 권장하지 않는다.** 광고 수익, 배포 목적 등 실제 사정을 고려해야 하는 법적 자기신고이며 이번 작업에서 대신 결정하거나 변경하지 않았다.

## 7. 이전 기능 명세형 문안 — 보관용

> **아래 설명·홍보 문구는 최신 저장본이 아니다.** 2026-09-09 후속 요청으로 3개 언어를 사용자 경험 중심으로 개정하고 원격 저장을 검증했다. 현재 문안은 [app-store-metadata-20260909.json](app-store-metadata-20260909.json)의 `localizations`를 사용한다. 한국어 설명은 “오늘은 무엇에 마음이 갔나요?”로 시작한다. 부제·키워드·심사 메모는 이번 개정에서 유지했다.

### 🇺🇸 English (Primary)

#### Description

```text
Record one interest each day. Revisit the words that caught your attention.

WAVY-Today's Wave connects a daily keyword with regional submission history
and your own record of interests.

- Today: submit one keyword per day using your iCloud account.
- Rankings: after submitting, see today's keywords for your device's region.
  Submission counts and likes are shown separately. Pull down to refresh.
- History: explore weeks, months, and years. Search keywords and open charts
  showing submission counts by day or month, not changes in rank.
- My log: revisit your own submissions by week, month, or year.
- Liked keywords: browse retained likes across all dates and regions, search
  them, or filter by period. Canceled likes are not retained.
- Comfortable viewing: system light and dark appearance, larger text support,
  and 10 interface languages.

Before today's submission, community history is available through yesterday.
Community content depends on actual participation and may be empty. Personal
lists begin empty and grow as you submit keywords and like them.

CloudKit features require an internet connection. Submitting and retrieving
personal records require an iCloud account. No separate WAVY registration is
needed. Keywords are public; do not submit private information. Daily
submissions cannot be edited. Contains banner advertising.
```

#### Keywords (100 chars max, comma-separated, no spaces)

```text
keyword,ranking,interests,daily,history,journal,likes,region,trends,wavy
```

#### Promotional Text (170 chars max)

```text
Record a daily interest, explore your region's history, and revisit the words you liked—all in one place.
```

### 🇰🇷 한국어 (Korean)

#### 설명

```text
하루 하나의 관심사를 남기고, 나의 취향이 쌓이는 과정을 돌아보세요.

WAVY-Today's Wave는 매일의 키워드, 지역별 입력 기록, 나의 관심사를 연결합니다.

- 오늘: iCloud 계정으로 하루에 키워드 하나를 제출하세요.
- 랭킹: 제출 후 기기 지역의 오늘 순위를 확인하세요. 입력 횟수와 좋아요를 구분하며,
  당겨서 새로고침할 수 있습니다.
- 히스토리: 주·월·년별로 키워드를 검색하고 날짜별·월별 입력 횟수 그래프를 살펴보세요.
  그래프는 순위 변화나 좋아요 수가 아닌 입력 횟수입니다.
- 내 기록: 내가 남긴 키워드를 주·월·년별로 돌아보세요.
- 좋아요한 키워드: 모든 날짜·지역의 유지 중인 좋아요를 모아 보고 검색하거나 기간으로
  필터링하세요. 취소한 좋아요는 남지 않습니다.
- 편안한 화면: 시스템 라이트·다크 모드, 큰 글자, 10개 언어 UI를 지원합니다.

오늘 제출 전에는 어제까지의 지역 히스토리를 볼 수 있습니다. 지역 콘텐츠는 실제 참여에
따라 달라지며 기록이 없을 수 있습니다. 개인의 기록은 처음에는 비어 있고 직접 입력하거나
좋아요할 때 쌓입니다.

CloudKit 기능에는 인터넷 연결이 필요하며, 제출과 개인 기록 조회에는 iCloud 계정이
필요합니다. 별도 WAVY 회원가입은 없습니다. 키워드는 공개되므로 개인정보를 입력하지
마세요. 하루 입력은 수정할 수 없습니다. 배너 광고가 포함됩니다.
```

#### 키워드

```text
웨이비,관심사,키워드,기록,히스토리,랭킹,좋아요,일상,트렌드,취향
```

#### 홍보 텍스트

```text
매일의 관심사, 우리 지역의 기록, 좋아요한 키워드까지. 오늘 남긴 한 단어에서 나의 취향을 돌아보세요.
```

### 🇯🇵 日本語 (Japanese)

#### 説明

```text
毎日ひとつの関心を記録して、心に留まった言葉を振り返りましょう。

WAVY-Today's Waveは、毎日のキーワード、地域の投稿履歴、自分の関心をつなぎます。

- 今日：iCloudアカウントで1日1回、キーワードを投稿。
- ランキング：投稿後に端末の地域の今日のランキングを確認。投稿数といいねを
  分けて表示し、下に引いて更新できます。
- 履歴：週・月・年でキーワードを検索し、日別・月別の投稿数をグラフで確認。
  グラフは順位の変化やいいね数ではなく、投稿数を表します。
- マイログ：自分の投稿を週・月・年ごとに振り返れます。
- いいねしたキーワード：全期間・全地域の現在も保持されているいいねを一覧で
  確認し、検索や期間フィルターを使えます。取り消したいいねは残りません。
- 見やすい画面：端末のライト・ダーク設定、大きな文字、10言語のUIに対応。

今日の投稿前は、昨日までの地域の履歴を閲覧できます。地域の内容は実際の利用状況に
よって異なり、記録がない場合もあります。個人の履歴は最初は空で、投稿やいいねに
応じて増えていきます。

CloudKitの機能にはインターネット接続が必要です。投稿と個人履歴の取得には
iCloudアカウントが必要ですが、WAVY独自の会員登録はありません。キーワードは
公開されるため、個人情報を入力しないでください。1日の投稿は編集できません。
バナー広告が含まれます。
```

#### キーワード

```text
キーワード,関心,記録,履歴,ランキング,いいね,毎日,トレンド,地域
```

#### プロモーションテキスト

```text
毎日の関心、地域の履歴、いいねした言葉をひとつの場所に。今日のひとことから、自分の関心を振り返りましょう。
```

> 나머지 7개 언어(zh-Hans, es, fr, de, pt-BR, ru, ar)는 앱 내 UI는 번역되어 있으나,
> App Store Connect 메타데이터(설명/키워드/홍보 텍스트)는 선택 사항입니다. 필요 시 동일한 톤으로 추가 번역 요청하면 됩니다.

## 8. 스크린샷

- 최신 패키지: [app-store-upload-ready/20260909-build12/README.md](app-store-upload-ready/20260909-build12/README.md).
- 한국어·영어·일본어 각 6장, 총 18장. 모두 1284×2778 RGB PNG, 알파 채널 없음.
- 오늘·랭킹·지역 히스토리·키워드 상세·내 입력 기록·좋아요 전체 기록의 실제 UI를 사용했다.
- 모든 이미지에 예시 데이터임을 명시했다. 실제 사용자 수나 Production 활동량이라고 주장하지 않는다.
- 6.9형 세트가 없는 iPhone 앱의 6.5형 슬롯에 사용할 수 있다. iPad 네이티브 화면이 아니다.
- 점검 시 원격 영어 슬롯에는 예전 이미지 4개와 동영상 3개가 있었다. 2026-09-09 후속 지시에 따라 스크린샷 교체는 사용자가 담당한다. 설명 작업에서는 원격 미디어 교체·동영상 수정은 하지 않았다.

## 9. 최종 제출 전 체크리스트

- [x] App Store Connect 앱 이름 확정: WAVY-Today's Wave
- [x] 앱 내부 개인정보처리방침·지원 링크 추가
- [x] 주·월·년 개인/지역 기록 및 전체 좋아요 조회·검색 구현
- [x] 10개 언어 128개 키 문법·키 일치·포맷 검사
- [x] 20개 단위 + 8개 작은 iPhone UI 회귀, iPad 호환 UI 3개 통과
- [x] 빌드 12 실기기 설치·실행, Release Archive 및 로컬 배포 IPA 생성
- [x] Production의 확인 대상 Queryable 인덱스와 본인 좋아요 Write 권한 점검
- [ ] **4.2: 신규 사용자가 실제 이용할 수 있는 콘텐츠·지속적 효용 확인**
- [ ] **1.2: 콘텐츠별 신고·처리 및 악성 사용자 차단 체계 보완**
- [ ] TestFlight 빌드 12에서 Production 신규 계정·좋아요·일일 경계·오류 흐름 검증
- [ ] 공개 개인정보처리방침 배포, 연락처·보존/삭제 운영 확정
- [ ] 실제 광고 동작·지역별 동의 및 App Privacy 답변 최종 확인
- [ ] 실제 UGC·운영 방식에 맞는 연령 등급 설문 확인
- [ ] EU DSA Trader 상태 신고 (Business 탭)
- [x] 잘못된 기존 설명(좋아요 없음·전 세계 실시간·완전 익명) 수정, 3개 언어 설명/홍보/키워드/부제 저장
- [x] 최신 기능·UMP 동작에 맞는 Review Notes 저장 및 서버 재조회 확인
- [ ] 스크린샷·동영상 정합성 확인 및 교체 (사용자 담당)
- [ ] UMP 포함 최신 빌드 업로드·선택 (사용자 담당, 빌드 12 업로드는 별도 완료 기록)
- [ ] 가격·배포 국가·권리자 표기 최종 확인
- [ ] 위 미완료 항목 처리 후 소유자 승인으로 심사 제출

