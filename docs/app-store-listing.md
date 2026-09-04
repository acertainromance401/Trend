# App Store Connect 등록 정보 (전 세계 배포 기준)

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
| 부제 (Subtitle, 30자 이내) | Today's one-word trend |
| 기본 언어 (Primary Language) | English (U.S.) |
| 카테고리 (Primary Category) | Social Networking |
| 카테고리 (Secondary Category, 선택) | Lifestyle |
| Copyright | `2026 JaeHyun Lim` |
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

## 4. App Review 정보 (App Review Information → Notes)

```text
This submission uses version 1.0.0, build 11. It addresses the reported issues
with permission localization and ranking loading feedback.

- The core interaction intentionally requires one successful daily keyword
  submission before TODAY'S WAVE is shown. On an iCloud-signed-in device, enter
  any keyword and tap Submit; the app then immediately opens the ranking for the
  review device's current country.
- The ranking reads DailySubmission records from the CloudKit Public Database using
  the current country and calendar date. Pull down on the ranking to refresh the
  current and previous day's live counts.
- After a successful submission, the app transitions to TODAY'S WAVE without
  waiting for the ranking request. A query error or a request taking longer than
  15 seconds shows a visible retry state instead of leaving the app loading.
- The optional App Tracking Transparency prompt is requested before Google Mobile
  Ads starts. Its usage description is localized through InfoPlist.strings for
  every language supported by the app, including English.
- Submitted keywords are anonymous aggregate entries: the app has no profiles,
  messaging, comments, or way to identify or contact another user. A blocklist
  and phone-number pattern filter are applied before submission.
- No account creation or third-party login is required; identity is derived
  from the device's iCloud account solely to enforce "one submission per day
  per user."
- Contains banner ads via Google AdMob (GoogleMobileAds SDK). On a fresh install,
  when tracking permission has not previously been determined, the App Tracking
  Transparency (ATT) prompt appears after the app becomes active. The ad SDK does
  not start and no ad request is made until the ATT response is received.
```

## 5. 앱 개인정보 보호 (App Privacy / Nutrition Label) 체크리스트

App Store Connect → App Privacy 설문에서 아래와 같이 답변합니다 (`PrivacyInfo.xcprivacy` 선언과 일치):

| 데이터 유형 | 수집 여부 | 용도 | 사용자 연결 / 추적 |
| --- | --- | --- | --- |
| 기기 ID (Device ID / Advertising ID) | 수집함 | 타사 광고, 개발자 광고, 분석 | 사용자 연결: 예 / 추적: 예 — AdMob |
| 대략적인 위치 (Coarse Location, IP 기반) | 수집함 | 타사 광고, 개발자 광고, 분석 | 사용자 연결: 예 / 추적: 아니요 — AdMob |
| 광고 데이터 (Advertising Data) | 수집함 | 타사 광고, 개발자 광고, 분석 | 사용자 연결: 예 / 추적: 아니요 — AdMob |
| 제품 상호작용 (Product Interaction) | 수집함 | 타사 광고, 개발자 광고, 분석 | 사용자 연결: 예 / 추적: 아니요 — AdMob |
| 충돌 데이터 (Crash Data) | 수집함 | 분석 | 사용자 연결: 아니요 / 추적: 아니요 — AdMob |
| 성능 데이터 (Performance Data) | 수집함 | 타사 광고, 개발자 광고, 분석 | 사용자 연결: 아니요 / 추적: 아니요 — AdMob |
| 기타 진단 데이터 (Other Diagnostic Data) | 수집함 | 타사 광고, 개발자 광고, 분석 | 사용자 연결: 아니요 / 추적: 아니요 — AdMob |
| 사용자 ID (User ID, iCloud 기반 익명 식별자) | 수집함 | 앱 기능 — 일일 제출 제한 목적 | 사용자 연결: 예 / 추적: 아니요 |
| 기타 사용자 콘텐츠 (제출한 키워드 텍스트) | 수집함 | 앱 기능 | 사용자 연결: 예 / 추적: 아니요 |
| 정확한 위치, 연락처, 결제 정보 등 | 수집 안 함 | - | - |

- "Data Used to Track You" 섹션: **예** (AdMob 광고 식별자) → ATT 프롬프트 이미 구현됨 (`NSUserTrackingUsageDescription`).
- "Data Linked to You": 사용자 ID(익명)는 계정에 연결되지만 실명/이메일 등 개인 식별 정보는 아님.

## 6. 연령 등급 (Age Rating) — 설문 답변표

App Store Connect → App Information → Age Rating → "Set Age Rating" 설문에서 아래 표 그대로 답변하면 됩니다.
(WAVY-Today's Wave에는 폭력/선정성/도박/공포 등 콘텐츠가 전혀 없고, 유일하게 해당되는 항목은 자유 텍스트 키워드 제출(UGC)뿐입니다.)

| 설문 항목 | 답변 |
| --- | --- |
| Cartoon or Fantasy Violence | None |
| Realistic Violence | None |
| Prolonged Graphic or Sadistic Realistic Violence | None |
| Sexual Content or Nudity | None |
| Graphic Sexual Content or Nudity | None |
| Profanity or Crude Humor | None |
| Alcohol, Tobacco, or Drug Use or References | None |
| Mature/Suggestive Themes | None |
| Horror/Fear Themes | None |
| Medical/Treatment Information | None |
| Gambling and Contests (실제 도박/경품 추첨 기능) | None |
| Simulated Gambling | None |
| Unrestricted Web Access (앱 내 웹뷰로 임의 웹사이트 접속 가능 여부) | No |
| Messaging / User-to-User Communication (1:1 메시지·채팅 기능) | No |
| **User-Generated Content** (자유 텍스트 게시/공유 기능) | **Yes** |
| Contests (자체 경품 이벤트 운영 여부) | No |

- 위 답변대로 하면 UGC=Yes 하나만 체크되고 나머지는 전부 None/No이므로, Apple이 자동 산정하는 등급은 보통 **4+ 또는 12+ 수준**에서 결정됩니다 (UGC 단독 항목은 폭력/선정성 항목처럼 자동으로 17+를 강제하지 않으며, 등급은 Apple 시스템이 조합해 산정 — 콘텐츠 필터/신고 기능이 없다는 점이 반영되어 12+로 나올 가능성이 있음).
- 최종 등급은 App Store Connect가 위 답변을 조합해 자동 계산하므로, 저장 후 표시되는 결과를 그대로 확인하시면 됩니다. 만약 예상보다 높은 등급(17+)이 나오면, 저에게 알려주시면 신고/차단 기능 추가 여부를 함께 검토하겠습니다.

## 6.5 EU 디지털서비스법(DSA) — Trader 상태 신고

App Store Connect → **Business** (또는 계약/세금/은행 정보 근처) 탭에 "Are you a trader according to the EU Digital Services Act (DSA)?" 질문이 있습니다.
전 세계(EU 포함) 배포를 선택하셨으므로 이 항목을 반드시 답변해야 EU 스토어에 노출됩니다.

**Apple의 Trader 정의**: 자신의 사업(trade)·직업(profession) 목적으로 계약 상대방에게 행위하는 자연인 또는 법인.

| 본인 상황 | 참고 |
| --- | --- |
| Apple Developer 계정: **Individual(개인)** | 사업자 등록 없이 개인 자격으로 앱을 배포 |
| 수익 모델: **AdMob 배너 광고** | 광고 수익이 있다는 사실만으로 자동으로 Trader가 되는 것은 아니며, Apple은 "사업/직업 목적의 상거래 행위 여부"를 기준으로 함 |
| 사업자등록/법인 없음 | 일반적으로 **비사업자(Not a trader)**로 신고하는 것이 개인 개발자의 통상적인 케이스 |

- 이 판단은 **법적 자기신고**이므로 최종 결정은 본인이 해야 합니다. 대체로 "사업자 등록 없이 개인 명의로, 부업/취미 성격으로 앱을 배포하고 AdMob 광고 수익만 있는 경우" → **"No, I am not a trader"**로 답변하는 개인 개발자가 많습니다.
- **"Not a trader"**로 답변하면: EU 상거래자 의무(사업자명·주소·연락처 등 추가 공개 정보) 없이 배포 가능.
- **"Trader"**로 답변하면: 상호명, 사업자 주소, 이메일/전화, 사업자등록번호 등 추가 정보를 입력해야 하며, 이 정보가 EU 소비자에게 공개됩니다.
- 나중에 사업자 등록을 하거나 매출이 커지면 이 설정은 App Store Connect에서 언제든 변경 가능합니다.

## 7. 설명 / 키워드 / 홍보 텍스트 — 언어별

### 🇺🇸 English (Primary)

#### Description

```text
Leave today's one keyword — see what the world is thinking about right now.

WAVY-Today's Wave is a minimalist ranking app that shows the keyword people
care about most, updated in real time throughout the day.

- Submit exactly one keyword per day
- See today's Top keywords ranked in real time
- Instantly find out where your keyword ranks
- Track rank changes (▲▼) compared to yesterday
- No sign-up — just start with your iCloud account

No clutter, no feed, no likes. Just one word, once a day.
```

#### Keywords (100 chars max, comma-separated, no spaces)

```text
trend,keyword,ranking,today,wave,realtime,poll,interest,viral,daily
```

#### Promotional Text (170 chars max)

```text
What's everyone thinking about right now? Check today's Top keyword ranking on WAVY.
```

### 🇰🇷 한국어 (Korean)

#### 설명

```text
매일 딱 하나의 키워드로 지금 이 순간 가장 관심 있는 것을 남겨보세요.

WAVY-Today's Wave는 오늘 하루, 사람들이 가장 많이 생각하는 키워드가 무엇인지 실시간으로 보여주는
초미니멀 랭킹 앱입니다.

- 하루에 딱 한 번, 키워드 하나만 입력
- 실시간으로 집계되는 오늘의 TOP 키워드 랭킹
- 내가 남긴 키워드가 몇 위인지 바로 확인
- 어제 대비 순위 변동(▲▼) 표시
- 회원가입 없이 iCloud 계정으로 바로 시작

복잡한 설정 없이, 오늘 당신의 관심사를 한 단어로 남겨보세요.
```

#### 키워드

```text
웨이비,트렌드,키워드,랭킹,오늘,관심사,실시간,인기검색어,화제,투표
```

#### 홍보 텍스트

```text
지금 이 순간 사람들이 가장 관심있는 키워드는? 오늘의 WAVY에서 확인하세요.
```

### 🇯🇵 日本語 (Japanese)

#### 説明

```text
今日のたった一言で、今この瞬間みんなが気にしていることを残そう。

WAVY-Today's Waveは、その日に人々が最も多く考えているキーワードをリアルタイムで
見せるミニマルなランキングアプリです。

- 1日に1回だけ、キーワードを1つ入力
- リアルタイムで集計される今日のTOPキーワードランキング
- 自分のキーワードが何位かすぐ確認
- 昨日との順位変動(▲▼)を表示
- 会員登録不要、iCloudアカウントですぐ開始

複雑な設定なしに、今日のあなたの関心を一言で残してみましょう。
```

#### キーワード

```text
トレンド,キーワード,ランキング,今日,ウェーブ,リアルタイム,投票,話題,検索,人気
```

#### プロモーションテキスト

```text
今この瞬間、みんなが一番気にしているキーワードは？WAVYで今すぐチェック。
```

> 나머지 7개 언어(zh-Hans, es, fr, de, pt-BR, ru, ar)는 앱 내 UI(`Localizable.strings`)는 이미 번역되어 있으나,
> App Store Connect 메타데이터(설명/키워드/홍보 텍스트)는 선택 사항입니다. 필요 시 동일한 톤으로 추가 번역 요청하면 됩니다.

## 8. 스크린샷

- App Store 업로드용 6.5인치 PNG 3장:
  - `WAVY-AppStore-01-One-Word.png`
  - `WAVY-AppStore-02-Your-Wave.png`
  - `WAVY-AppStore-03-Todays-Wave.png`
- 세 파일 모두 1284×2778 RGB PNG이며, 실제 앱 UI가 각 이미지 높이의 100%, 74.5%, 74.8%를 차지한다.
- 합본 광고 포스터 PDF: `docs/WAVY-App-Store-Posters-6.5.pdf` (3페이지). App Store Connect에는 PDF가 아니라 위 PNG 3장을 순서대로 업로드한다.
- 6.7"/6.5" 디스플레이 슬롯에 업로드. 6.9"(iPhone 16 Pro Max) 슬롯이 별도로 필수 요구되는 경우, 같은 시뮬레이터로 1320×2868 사이즈를 추가로 준비.

## 9. 최종 제출 전 체크리스트

- [x] App Store Connect 앱 이름 확정: WAVY-Today's Wave
- [ ] Guideline 1.2 대응: 랭킹 키워드 신고 기능 및 신고 처리 절차 제공
- [ ] 앱 내부에서 개인정보처리방침과 지원 연락처에 접근 가능하도록 제공
- [ ] 위 App Privacy 설문 답변 입력
- [ ] 연령 등급 설문에서 User-Generated Content = Yes로 답변
- [x] CloudKit Production에서 `DailySubmission.countryCode`와 `DailySubmission.dateKey`를 Queryable로 확인하고, 제출 후 국가별 순위용 샘플 데이터를 준비
- [ ] EU DSA Trader 상태 신고 (Business 탭)
- [x] Review Notes에 4번 항목 반영
- [ ] 스크린샷 업로드 (6.7"/6.5" 필수, 6.9" 요구 시 추가)
- [x] 빌드 선택 (버전 1.0.0, 빌드 11)
- [ ] 가격: 무료, 배포 국가: 전체
