# 개발 가이드

## 1. 개발 환경

### 필수 도구

- macOS
- Xcode와 iOS 17 SDK 이상
- XcodeGen
- Git

Homebrew를 사용한다면 XcodeGen은 다음과 같이 설치한다.

```bash
brew install xcodegen
```

의존성인 Google Mobile Ads SDK는 Swift Package Manager가 Xcode 프로젝트를 열거나 빌드할 때 해결한다.

## 2. 프로젝트 생성

`TrendApp/project.yml`이 프로젝트 설정의 소스 오브 트루스다. 설정을 바꾼 뒤 생성된 `project.pbxproj`만 직접 수정하면 다음 생성 때 변경이 사라질 수 있다.

```bash
cd TrendApp
rm -rf Trend.xcodeproj
xcodegen generate
open Trend.xcodeproj
```

이 저장소에서는 리소스 폴더를 `sources` 아래 `buildPhase: resources`로 선언한다. 이 형태를 유지해야 현지화된 `Localizable.strings`가 `PBXResourcesBuildPhase`와 `PBXVariantGroup`에 포함된다.

프로젝트 생성 후 다음을 확인한다.

```bash
grep -n "PBXResourcesBuildPhase\|PBXVariantGroup" Trend.xcodeproj/project.pbxproj
```

## 3. 서명과 서비스 설정

현재 설정에는 운영 프로젝트의 값이 들어 있다.

| 항목 | 현재 값 또는 위치 |
| --- | --- |
| Bundle ID | `com.trend.app.Trend` |
| Development Team | `VQZUAA6R4Z` |
| CloudKit container | `iCloud.com.trend.app.Trend` |
| 앱 버전 | `1.0.0` |
| 빌드 번호 | `6` |
| AdMob App ID | `TrendApp/project.yml`의 `GADApplicationIdentifier` |
| AdMob Unit ID | `TrendApp/Sources/BannerAdView.swift` |

다른 Apple Developer 계정으로 실행할 때는 `project.yml`, entitlements, `CloudKitService`, 광고 ID를 함께 변경한 뒤 프로젝트를 다시 생성한다. CloudKit 상세 설정은 [CloudKit 설정](cloudkit-setup.md)을 따른다.

## 4. 빌드

Xcode에서는 `Trend` 스킴과 iPhone 대상을 선택해 빌드한다. 명령행에서 서명 없이 컴파일을 확인하려면 저장소 루트에서 실행한다.

```bash
xcodebuild \
  -project TrendApp/Trend.xcodeproj \
  -scheme Trend \
  -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO build
```

실제 CloudKit 제출 검증은 iCloud에 로그인된 실기기 또는 적절히 설정된 개발 환경이 필요하다.

## 5. 스크린샷 모드

실제 CloudKit 데이터와 광고 없이 고정된 한국어 순위 샘플을 표시할 수 있다.

1. Xcode에서 `Product > Scheme > Edit Scheme`을 연다.
2. `Run > Arguments`의 `Arguments Passed On Launch`에 `-uiScreenshotMode`를 추가한다.
3. 앱을 실행한다.

이 모드에서는 제출 완료 상태로 시작하고 `RankingView`의 배너 광고를 숨긴다. 저장소의 기존 6.5인치 스크린샷은 `docs/app-store-screenshots-6.5/`에 있다.

## 6. 현지화

한국어 리터럴이 현지화 키 역할을 한다. SwiftUI의 정적 `Text`와 `TextField`는 이를 자동으로 찾는다. 런타임에 만든 문자열은 `NSLocalizedString`을 명시적으로 사용한다.

숫자가 포함된 문장은 자동 생성 키에 의존하지 않고 명명된 포맷 키를 사용한다.

```swift
Text(verbatim: String(
    format: NSLocalizedString("count_short_format", value: "%d회", comment: ""),
    count
))
```

새 UI 문자열을 추가할 때는 `TrendApp/Resources` 아래 10개 `.lproj/Localizable.strings`에 같은 키를 추가하고, 포맷 지정자의 개수와 타입이 모든 언어에서 같은지 확인한다.

## 7. 코드 변경 원칙

- 화면 표현은 SwiftUI View에 둔다.
- 제출, 정규화, 순위와 캐시 규칙은 `KeywordStore` 또는 모델에 둔다.
- CloudKit API 세부사항은 `CloudKitService`에 둔다.
- 프로젝트 설정은 `project.yml`을 먼저 변경하고 Xcode 프로젝트를 재생성한다.
- 번들 ID, CloudKit 컨테이너, 광고 식별자를 코드 여러 곳에서 바꿀 때 누락 여부를 검색한다.
- 개인정보 수집 또는 SDK 동작을 바꾸면 개인정보 매니페스트, 개인정보처리방침, App Store Privacy 답변을 함께 갱신한다.

## 8. 검증 체크리스트

현재 XCTest 타깃은 없다. 변경 후 최소 검증은 다음과 같다.

- [ ] XcodeGen 프로젝트 생성 성공
- [ ] generic iOS 빌드 성공
- [ ] iCloud 미로그인 상태에서 오류 메시지 확인
- [ ] 첫 제출과 중복 제출 차단 확인
- [ ] 같은 키워드 집계 증가 확인
- [ ] 내 순위 및 상승·하락·신규 표시 확인
- [ ] pull-to-refresh 확인
- [ ] 10개 언어에서 주요 화면 잘림과 포맷 확인
- [ ] 광고 로드 및 ATT 권한 흐름 확인
- [ ] 스크린샷 모드에서 CloudKit과 광고가 비활성화되는지 확인

## 9. 권장 테스트 추가 순서

1. `KeywordNormalizer`의 공백, NFC, 대소문자 테스트
2. 동률을 포함한 순위 및 변동 계산 테스트
3. 콘텐츠 필터와 전화번호 패턴 테스트
4. CloudKit 서비스를 프로토콜로 분리한 `KeywordStore` 제출 상태 테스트
5. 입력부터 순위 화면까지 UI 테스트
