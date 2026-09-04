# WAVY

> 하루 한 번의 키워드로 만드는 오늘의 관심도 순위

WAVY는 사용자가 직접 제출한 키워드를 국가별로 집계해 오늘의 관심사를 보여주는 iOS 앱입니다. 외부 검색량이나 뉴스 데이터를 사용하지 않으며, 각 사용자의 하루 한 번 제출을 하나의 투표로 취급합니다.

```text
앱 실행 → 오늘의 키워드 제출 → 내 순위 확인 → 전체 순위 확인
```

## 주요 기능

- iCloud 계정 기준 하루 한 번 키워드 제출
- 기기 지역 설정을 사용한 국가별 일간 집계
- 오늘 순위와 어제 대비 상승, 하락, 유지, 신규 진입 표시
- 내 키워드와 순위를 별도로 강조
- 당겨서 최신 순위 새로고침
- 기본 유해 표현 및 한국 휴대전화 번호 형식 필터링
- Google AdMob 적응형 배너 광고와 App Tracking Transparency 요청
- 한국어, 영어, 일본어, 중국어 간체, 스페인어, 프랑스어, 독일어, 포르투갈어(브라질), 러시아어, 아랍어 지원

## 기술 구성

| 영역 | 기술 |
| --- | --- |
| 플랫폼 | iOS 17 이상, iPhone |
| UI | SwiftUI |
| 상태 관리 | Combine의 `ObservableObject` |
| 데이터 | CloudKit Public Database의 `DailySubmission`, UserDefaults 로컬 캐시 |
| 광고 | Google Mobile Ads SDK 13.9.0 이상 |
| 프로젝트 생성 | XcodeGen |
| 언어 | Swift 5 |

## 시작하기

### 요구 사항

- macOS와 Xcode
- iOS 17 이상을 실행하는 시뮬레이터 또는 iPhone
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)
- CloudKit capability를 사용할 Apple Developer 서명 설정

### 실행

```bash
cd TrendApp
xcodegen generate
open Trend.xcodeproj
```

Xcode에서 `Trend` 스킴을 선택해 실행합니다. 키워드 제출에는 iCloud 로그인이 필요합니다. 저장소에 포함된 번들 ID, 개발 팀, CloudKit 컨테이너, AdMob 식별자는 현재 배포 환경 값이므로 포크나 별도 배포에서는 자신의 값으로 교체해야 합니다.

명령행 빌드 예시는 다음과 같습니다.

```bash
xcodebuild \
  -project TrendApp/Trend.xcodeproj \
  -scheme Trend \
  -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO build
```

## 문서

| 문서 | 내용 |
| --- | --- |
| [프로젝트 포트폴리오](docs/WAVY-portfolio.pdf) | 실제 화면과 설계·구현 내용을 정리한 A4 PDF ([편집 원본](docs/WAVY-portfolio.typ)) |
| [제품 명세](docs/product-spec.md) | 제품 목표, 사용자 흐름, 기능 범위, 정책 |
| [아키텍처](docs/architecture.md) | 모듈 책임, 데이터 흐름, 랭킹 및 제출 로직 |
| [개발 가이드](docs/development.md) | 환경 설정, 빌드, 현지화, 디버깅, 기여 절차 |
| [CloudKit 설정](docs/cloudkit-setup.md) | 컨테이너, 레코드 타입, 필드, 인덱스, 배포 |
| [운영 및 출시](docs/operations-and-release.md) | 운영 점검, 개인정보, 출시 체크리스트, 알려진 위험 |
| [App Store 등록 정보](docs/app-store-listing.md) | 스토어 메타데이터와 심사 입력 자료 |
| [개인정보처리방침](docs/privacy-policy.html) | 공개용 개인정보처리방침 |

## 저장소 구조

```text
TrendApp/
├── Sources/                 # SwiftUI 화면, 상태, CloudKit 및 광고 코드
├── Resources/               # 에셋, 현지화, 개인정보 매니페스트
├── project.yml              # XcodeGen의 프로젝트 소스
├── Info.plist
├── Trend.entitlements
└── Trend.xcodeproj/         # 생성된 Xcode 프로젝트
docs/                        # 제품, 개발, 운영 및 App Store 문서
```

## 현재 제한

- 자동화 테스트 타깃이 아직 없습니다.
- 랭킹 조회는 국가와 날짜당 최대 200개의 `DailySubmission`으로 제한되며, CloudKit cursor를 아직 처리하지 않습니다.
- 신고 및 차단 UI, 운영자용 콘텐츠 검토 도구가 없습니다.
- 클라이언트가 Public Database의 원본 제출을 직접 생성하므로, 변조된 클라이언트에 대한 강한 서버 측 방어는 아직 없습니다.
- 날짜 경계와 국가 분류는 서버 고정값이 아니라 사용자의 현재 시간대와 기기 지역 설정을 따릅니다.

자세한 위험과 출시 전 확인 사항은 [운영 및 출시](docs/operations-and-release.md)를 참고하세요.

## 라이선스

이 프로젝트는 [MIT License](LICENSE)로 배포됩니다.
