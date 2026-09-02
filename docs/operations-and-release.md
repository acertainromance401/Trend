# 운영 및 출시 가이드

## 1. 문서 목적

이 문서는 WAVY의 배포, 개인정보, 콘텐츠 운영, 장애 점검을 위한 기준이다. App Store에 직접 입력할 문구와 값은 [App Store 등록 정보](app-store-listing.md)에서 관리한다.

## 2. 환경과 외부 서비스

| 서비스 | 용도 | 운영 위치 |
| --- | --- | --- |
| Apple CloudKit Public Database | 제출 기록 및 국가별 일간 집계 | CloudKit Dashboard |
| Google AdMob | 순위 화면 배너 광고 | Google AdMob Console |
| App Store Connect | 빌드, 심사, 개인정보 답변, 배포 | App Store Connect |
| GitHub Pages | 개인정보처리방침 공개 | `docs/privacy-policy.html` |
| GitHub Issues | 사용자 지원 채널 | 저장소 Issues |

## 3. 출시 전 체크리스트

### 코드와 빌드

- [ ] `project.yml`에서 버전과 빌드 번호 증가
- [ ] XcodeGen으로 프로젝트 재생성
- [ ] Release 구성의 generic iOS 빌드 성공
- [ ] Archive 및 App Store Connect 업로드 성공
- [ ] Debug용 실행 인자 `-uiScreenshotMode`가 배포 스킴에 없는지 확인
- [ ] 실제 AdMob App ID와 광고 단위 ID 확인
- [ ] `ITSAppUsesNonExemptEncryption` 답변이 실제 암호화 사용과 일치하는지 확인

### CloudKit

- [ ] Development 스키마 변경을 Production에 배포
- [ ] `KeywordCount.countryCode`, `dateKey`의 Queryable 인덱스 확인
- [ ] Production Security Roles 검토
- [ ] TestFlight에서 첫 제출, 중복 제출 차단, 오늘·어제 순위 조회 확인
- [ ] iCloud 미로그인 및 네트워크 오류 상태 확인

### UI와 현지화

- [ ] 10개 지원 언어에서 입력 및 순위 화면 확인
- [ ] 긴 번역과 아랍어 RTL 레이아웃 확인
- [ ] Dynamic Type과 작은 iPhone 화면에서 잘림 확인
- [ ] App Store 스크린샷과 실제 UI 일치 확인
- [ ] VoiceOver 레이블과 대비 확인

### App Store와 정책

- [ ] App Privacy 답변과 `PrivacyInfo.xcprivacy` 일치 확인
- [ ] 공개 개인정보처리방침의 수집 항목, 연락처, 갱신일 확인
- [ ] ATT 설명과 실제 추적 동작 확인
- [ ] UGC 연령 등급 및 심사 노트 확인
- [ ] 지원 URL과 개인정보처리방침 URL 접근 확인
- [ ] EU DSA trader 상태 재확인
- [ ] 최신 빌드 번호 선택

## 4. 현재 문서 및 설정 불일치

출시 전에 아래 항목은 반드시 소유자가 최종 값을 결정하고 맞춰야 한다.

1. `PrivacyInfo.xcprivacy`는 `NSPrivacyTracking`을 `false`로 선언하면서 Device ID 항목은 tracking에 사용한다고 선언한다. Google Mobile Ads의 실제 데이터 처리와 Apple의 최신 정의를 기준으로 선언을 재검토해야 한다.
2. `docs/privacy-policy.html`의 문의 이메일은 `wogus5128@gmail.com`이고 `docs/app-store-listing.md`의 지원 이메일은 `acertainromance401@gmail.com`이다.
3. 개인정보처리방침은 CloudKit 데이터의 구체적인 삭제 요청 처리 기간과 보존 기간을 정하지 않는다.

이 문서에서는 불일치를 임의로 법적 판단해 수정하지 않는다. 출시 담당자가 정책과 실제 SDK 동작을 확인한 뒤 세 파일을 함께 갱신해야 한다.

## 5. 개인정보 데이터 맵

| 데이터 | 출처 | 목적 | 저장 또는 처리 주체 |
| --- | --- | --- | --- |
| CloudKit 사용자 레코드 ID | iCloud 계정 | 하루 1회 제출 제한 | Apple CloudKit Public DB |
| 키워드 원문 및 정규화 값 | 사용자 입력 | 순위 집계와 표시 | Apple CloudKit Public DB |
| 국가 코드 | 기기 Locale | 국가별 순위 | Apple CloudKit Public DB |
| 현지 날짜 키 | 기기 시간대 | 일간 제출과 집계 | Apple CloudKit Public DB |
| 제출 시각과 키워드 캐시 | 앱 동작 | 빠른 화면 복원 | 기기 UserDefaults |
| 광고 식별자 및 광고 데이터 | 기기와 광고 상호작용 | 광고 및 측정 | Google Mobile Ads SDK |

사용자가 앱을 삭제하면 UserDefaults 캐시는 삭제되지만 CloudKit Public Database의 제출 및 집계 레코드는 자동으로 삭제되지 않는다.

## 6. 콘텐츠 운영

현재 앱은 사용자 생성 콘텐츠를 공개 순위에 표시하지만 신고·차단·관리자 검토 기능이 없다. 운영 중에는 최소한 다음 절차가 필요하다.

- 지원 이메일 또는 GitHub Issues를 통한 삭제·신고 접수
- 신고 대상의 국가 코드, 날짜, 표시 키워드 기록
- CloudKit Dashboard에서 원본 제출과 집계 레코드 확인
- 명백한 개인정보, 괴롭힘, 혐오 콘텐츠의 숨김 또는 삭제
- 반복 패턴을 클라이언트 차단 목록에 반영하되 일반 욕설과 비판 표현을 과도하게 차단하지 않음
- 처리 결과 및 정책 변경 기록

공개 출시 규모가 커지기 전에 인앱 신고, 운영자 검토, 누적 신고 기반 임시 숨김을 구현하는 것이 권장된다.

## 7. 모니터링 항목

별도 관측 시스템은 아직 없다. CloudKit Dashboard와 사용자 문의를 통해 다음을 정기 확인한다.

- 국가별 일일 `DailySubmission` 수
- `DailySubmission` 수와 `KeywordCount.count` 합계의 차이
- 비정상적으로 빠르게 증가한 키워드
- 같은 표시 키워드가 여러 정규화 값으로 분산되는 현상
- 순위 쿼리 오류와 200건 한도 도달 여부
- AdMob 정책 경고와 광고 로드 상태
- 크래시 및 심사 피드백

## 8. 장애 대응

### 제출 불가

1. CloudKit 시스템 상태를 확인한다.
2. Production 컨테이너와 Security Roles를 확인한다.
3. iCloud 로그인, 앱 버전, 국가, 날짜, 오류 메시지를 수집한다.
4. `DailySubmission` 생성과 `KeywordCount` 증가 중 어느 단계에서 실패했는지 확인한다.

### 순위가 비거나 오래됨

1. `KeywordCount`의 국가·날짜 값을 확인한다.
2. Queryable 인덱스와 Production 스키마 배포 여부를 확인한다.
3. 200건 한도와 cursor 미처리 영향을 확인한다.
4. 앱 재실행 및 pull-to-refresh 결과를 비교한다.

### 부적절한 키워드 노출

1. 증거와 해당 국가·날짜를 기록한다.
2. CloudKit에서 관련 집계와 제출 기록을 확인한다.
3. 정책에 따라 레코드를 숨기거나 삭제한다.
4. 영향을 받은 순위의 정합성을 확인한다.
5. 재발 방지 필터 또는 신고 기능 개선 이슈를 만든다.

## 9. 알려진 기술 위험과 우선순위

| 우선순위 | 위험 | 권장 대응 |
| --- | --- | --- |
| 높음 | 제출 저장과 집계 증가의 부분 실패 | 신뢰 가능한 서버 또는 원자적 처리 가능한 구조로 이전 |
| 높음 | 클라이언트 직접 쓰기로 인한 조작 가능성 | 서버 검증, App Attest, rate limit 검토 |
| 높음 | 신고·차단 부재 | 인앱 신고 및 운영자 검토 흐름 구현 |
| 중간 | 200건 이후 순위 누락 | CloudKit cursor 페이지네이션 구현 |
| 중간 | 기기 시간대·지역 변경으로 경계 우회 | 서버 기준 날짜와 검증된 국가 정책 도입 |
| 중간 | 자동화 테스트 부재 | 정규화와 순위부터 단위 테스트 추가 |
| 낮음 | 표시 문자열이 마지막 제출 표기로 변경 | 대표 표기 선택 규칙 정의 |

## 10. 릴리스 후 확인

- [ ] App Store 제품 페이지와 개인정보처리방침 URL 확인
- [ ] 실제 사용자 환경에서 CloudKit Production 쓰기와 읽기 확인
- [ ] ATT 선택별 광고 동작 확인
- [ ] 지원 채널 문의 수신 확인
- [ ] 첫 24시간 제출 수와 집계 합계 비교
- [ ] 다음 릴리스에 반영할 심사 및 사용자 피드백 기록
