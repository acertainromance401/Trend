# 운영 및 출시 가이드

> 2026-09-09 갱신. 빌드 12의 제작·검증은 완료했지만 심사 제출은 보류한다. 실제 판정과 미완료 항목은 [app-review-20260909.md](app-review-20260909.md)를 우선한다.

## 1. 문서 목적

이 문서는 WAVY의 배포, 개인정보, 콘텐츠 운영, 장애 점검을 위한 기준이다. App Store에 직접 입력할 문구와 값은 [App Store 등록 정보](app-store-listing.md)에서 관리한다.

## 2. 환경과 외부 서비스

| 서비스 | 용도 | 운영 위치 |
| --- | --- | --- |
| Apple CloudKit Public Database | 제출·좋아요 원본, 지역 히스토리·개인 기록 | CloudKit Dashboard |
| Google AdMob | 순위 화면 배너 광고 | Google AdMob Console |
| App Store Connect | 빌드, 심사, 개인정보 답변, 배포 | App Store Connect |
| GitHub Pages | 개인정보처리방침 공개 | [privacy-policy.html](privacy-policy.html) |
| GitHub Issues | 사용자 지원 채널 | 저장소 Issues |

## 3. 출시 전 체크리스트

### 코드와 빌드

- [x] 버전 1.0.0 / 빌드 12 설정 및 XcodeGen 정상 재생성
- [x] 서명 Debug 빌드·iPhone 12 mini 설치·실제 모드 실행
- [x] Release generic iOS Archive 성공
- [x] 업로드하지 않는 별도 export 설정으로 배포 서명 IPA 생성
- [x] Apple Distribution 서명, `get-task-allow=false`, CloudKit Production entitlement 확인
- [x] Release에서 screenshot-mode 값이 항상 false이며 기본 실행 스킴에 샘플 인자 없음
- [x] 기존 운영 AdMob ID 보존, DEBUG 공식 테스트 배너 단위 사용
- [x] 내보낸 앱의 `ITSAppUsesNonExemptEncryption=false`, iOS 17.0+, iPhone family 1 확인
- [ ] App Store Connect 업로드 처리·서버 측 바이너리 검증

### CloudKit

- [x] 새 좋아요 전체 조회는 기존 `KeywordLike.userID` 인덱스를 사용하며 신규 레코드 타입 불필요
- [x] `DailySubmission.countryCode/dateKey`와 `KeywordLike.userID/countryCode/dateKey/normalizedKeyword` Queryable 확인
- [x] 본인 좋아요 수정/삭제를 위한 `_creator` Write 확인, 다른 사용자의 쓰기 권한 확대 없음
- [x] 모든 cursor를 읽고 조회 실패와 빈 결과를 구분하는 코드 확인
- [x] 알려진 `review-seed` 표본을 실제 집계에서 제외, Production 레코드 자체는 변경하지 않음
- [ ] 실제 새 사용자가 조회할 지역·기간의 콘텐츠 충분성 확인
- [ ] TestFlight 빌드 12에서 첫 제출, 중복 제출 차단, 오늘·어제·개인 기록 조회 확인
- [ ] 별도 테스트 계정의 좋아요 저장/취소·계정 전환·오프라인·일일 경계 검증

### UI와 현지화

- [x] 10개 언어 128개 키의 문법·중복·키 일치·형식 인자 검사
- [x] 독일어 최대 Dynamic Type와 아랍어 RTL UI 시나리오
- [x] 작은 iPhone 8개 기능 UI 회귀, iPad 호환 모드 3개 시나리오 통과
- [x] VoiceOver용 버튼 레이블·최소 44pt 터치 높이·핵심 텍스트 대비 검사
- [x] 현재 실제 UI 기반의 한국어·영어·일본어 스토어 이미지 18장 준비
- [ ] 원어민 표현 검수 및 나머지 언어 전체 화면의 시각 검수
- [ ] VoiceOver 사용자 흐름·실제 광고 로딩/회전/동의 조합의 전수 실기기 점검
- [ ] App Store Connect 이미지 교체 및 기존 미리보기 동영상과 새 UI 정합성 확인

### App Store와 정책

- [ ] App Privacy 답변과 `PrivacyInfo.xcprivacy` 일치 확인
- [ ] 공개 개인정보처리방침의 수집 항목, 연락처, 갱신일 확인
- [ ] ATT 설명과 실제 추적 동작 확인
- [ ] UGC 연령 등급 및 심사 노트 확인
- [ ] 지원 URL과 개인정보처리방침 URL 접근 확인
- [ ] EU DSA trader 상태 재확인
- [ ] 최신 빌드 번호 선택

## 4. 개인정보 및 공개 문서의 남은 차이

1. 내보낸 앱 루트 매니페스트는 앱 자체의 User ID·Other User Content만 선언한다. 과거 문서의 `NSPrivacyTracking=false`와 Device ID 추적 선언 충돌은 현재 파일에 없다. 광고 SDK·UMP의 자체 매니페스트가 앱에 포함됨을 확인했으며 같은 광고 선언을 루트에 중복 추가하지 않는다.
2. 로컬 [privacy-policy.html](privacy-policy.html)은 계정 연결 식별자, 좋아요 시각, Public DB, 자동 만료 없음, 앱 삭제와 서버 삭제의 차이를 반영해 2026-09-09로 갱신했다. 점검 시 공개 URL은 아직 2026-08-26 내용이었다. 커밋·푸시·배포하지 않았으므로 공개 반영은 별도 필요하다.
3. 정책의 문의 이메일은 <wogus5128@gmail.com>, 스토어 문서의 지원 이메일은 <acertainromance401@gmail.com>이다. 소유자가 실제 수신·처리 채널을 확정해야 한다.
4. 서버 데이터 일괄 삭제 UI와 자동 보존기한은 없다. 설치 삭제는 서버 기록 삭제가 아니다. 지원을 통한 삭제 처리 절차·기한을 실제 운영 가능하게 확정하고 공개해야 한다.
5. ATT와 지역별 광고 동의는 별개다. UMP SDK가 의존성에 포함됐다는 사실만으로 동의 UI·지역별 운영이 구현됐다고 볼 수 없다.

정책·권리자·DSA·연령 등급을 임의로 확정하지 않는다. 실제 서비스 운영과 일치하도록 소유자의 최종 확인이 필요하다.

## 5. 개인정보 데이터 맵

| 데이터 | 출처 | 목적 | 저장 또는 처리 주체 |
| --- | --- | --- | --- |
| CloudKit 사용자 레코드 ID | iCloud 계정 | 하루 1회 제출 제한, 본인 제출·좋아요 조회 | Apple CloudKit Public DB |
| 키워드 원문 및 정규화 값 | 사용자 입력 | 순위 집계와 표시 | Apple CloudKit Public DB |
| 국가 코드 | 기기 Locale | 국가별 순위 | Apple CloudKit Public DB |
| 현지 날짜 키 | 기기 시간대 | 일간 제출과 집계 | Apple CloudKit Public DB |
| 좋아요한 키워드·국가·날짜·시각 | 사용자 반응 | 일간 좋아요 수, 전체 좋아요 기록 | Apple CloudKit Public DB |
| 제출 시각과 키워드 캐시 | 앱 동작 | 빠른 화면 복원 | 기기 UserDefaults |
| 광고 식별자 및 광고 데이터 | 기기와 광고 상호작용 | 광고 및 측정 | Google Mobile Ads SDK |

사용자가 앱을 삭제하면 UserDefaults 캐시는 삭제되지만 CloudKit Public Database의 제출·좋아요 레코드는 자동으로 삭제되지 않는다. 서버 좋아요 취소가 성공하면 해당 레코드는 삭제되며 취소 이력을 별도로 보관하지 않는다.

## 6. 콘텐츠 운영

현재 앱은 사용자 생성 콘텐츠를 공개 순위에 표시한다. 정보 화면에 지원 링크가 있지만 **콘텐츠별 인앱 신고, 악성 사용자 차단, 운영자 검토 큐는 없다.** 지원 링크나 소수의 문자열 필터만으로 Guideline 1.2 대응 완료라고 하지 않는다. 공개 재제출 전 다음 절차와 실제 기능을 함께 정비해야 한다.

- 지원 이메일 또는 GitHub Issues를 통한 삭제·신고 접수
- 신고 대상의 국가 코드, 날짜, 표시 키워드 기록
- CloudKit Dashboard에서 원본 제출 레코드 확인
- 명백한 개인정보, 괴롭힘, 혐오 콘텐츠의 숨김 또는 삭제
- 반복 패턴을 클라이언트 차단 목록에 반영하되 일반 욕설과 비판 표현을 과도하게 차단하지 않음
- 처리 결과 및 정책 변경 기록

앱 규모와 무관하게 UGC에 적합한 필터·신고·처리·차단 체계를 검토해야 한다. 단순 누적 신고만으로 자동 삭제하면 악의적 신고로 정상 콘텐츠를 숨길 수 있으므로 검토·오탐 복구도 설계해야 한다.

## 7. 모니터링 항목

별도 관측 시스템은 아직 없다. CloudKit Dashboard와 사용자 문의를 통해 다음을 정기 확인한다.

- 국가별 일일 `DailySubmission` 수
- 국가·날짜별 `DailySubmission` 수와 화면 집계 결과의 일치 여부
- 비정상적으로 빠르게 증가한 키워드
- 같은 표시 키워드가 여러 정규화 값으로 분산되는 현상
- 순위·히스토리 쿼리 오류, cursor별 읽기 완료 여부, 응답 시간과 처리 건수
- AdMob 정책 경고와 광고 로드 상태
- 크래시 및 심사 피드백

## 8. 장애 대응

### 제출 불가

1. CloudKit 시스템 상태를 확인한다.
2. Production 컨테이너와 Security Roles를 확인한다.
3. iCloud 로그인, 앱 버전, 국가, 날짜, 오류 메시지를 수집한다.
4. `DailySubmission` 생성과 제출 후 랭킹 조회 중 어느 단계에서 실패했는지 확인한다.

### 순위가 비거나 오래됨

1. `DailySubmission`의 국가·날짜 값을 확인한다.
2. Queryable 인덱스와 Production 스키마 배포 여부를 확인한다.
3. cursor 전체 조회가 완료됐는지, 중간 오류·필터·선택 기간의 기준일을 확인한다. 현재 코드는 첫 200건에서 멈추지 않는다.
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
| 높음 | 4.2: 실제 콘텐츠 부족·신규 사용자의 빈 화면 | 정당한 실제 참여 및 첫날부터 반복 사용할 효용 검증. 표본을 실제 활동으로 위장하지 않음 |
| 높음 | 클라이언트 원본 제출 위변조 가능성 | 신뢰 가능한 서버 또는 App Attest 기반 검증으로 이전 |
| 높음 | 클라이언트 직접 쓰기로 인한 조작 가능성 | 서버 검증, App Attest, rate limit 검토 |
| 높음 | 신고·차단 부재 | 인앱 신고 및 운영자 검토 흐름 구현 |
| 중간 | 연간 원본 전체 조회의 비용 증가 | 현재 31일 묶음/최대 3개 동시 요청을 계측하고 서버 일별 집계로 전환 검토 |
| 중간 | 기기 시간대·지역 변경으로 경계 우회 | 서버 기준 날짜와 검증된 국가 정책 도입 |
| 중간 | 실제 CloudKit·계정 전환·광고 통합 테스트 미완료 | 구현된 20개 단위/8개 UI 검사와 별도로 TestFlight 통합 검증 |
| 낮음 | 동의어·언어별 키워드가 따로 집계됨 | 현재 문자열 정규화 범위를 명확히 안내하고 의미 병합은 별도 제품 결정 |

## 10. 릴리스 후 확인

- [ ] App Store 제품 페이지와 개인정보처리방침 URL 확인
- [ ] 실제 사용자 환경에서 CloudKit Production 쓰기와 읽기 확인
- [ ] ATT 선택별 광고 동작 확인
- [ ] 지원 채널 문의 수신 확인
- [ ] 첫 24시간 제출 수와 화면 집계 결과 비교
- [ ] 다음 릴리스에 반영할 심사 및 사용자 피드백 기록

