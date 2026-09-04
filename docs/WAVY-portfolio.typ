#let ink = rgb("#111326")
#let muted = rgb("#676A7D")
#let accent = rgb("#5557E8")
#let accent-soft = rgb("#ECECFF")
#let green = rgb("#22A66F")
#let coral = rgb("#E95F67")
#let paper = rgb("#F7F7FB")
#let rule = rgb("#DDDDEA")

#set page(
  paper: "a4",
  margin: (x: 18mm, y: 16mm),
  fill: white,
  numbering: "1 / 7",
  number-align: right,
  footer-descent: 8mm,
)
#set text(font: "Apple SD Gothic Neo", size: 10pt, fill: ink)
#set par(leading: 0.72em, justify: false)
#set heading(numbering: none)
#show heading.where(level: 1): it => block(above: 0pt, below: 12pt)[
  #text(size: 27pt, weight: "bold", fill: ink)[#it.body]
]
#show heading.where(level: 2): it => block(above: 12pt, below: 7pt)[
  #text(size: 14pt, weight: "bold", fill: ink)[#it.body]
]
#show link: underline

#let eyebrow(value) = text(size: 8pt, weight: "bold", fill: accent, tracking: 1.2pt)[#upper(value)]
#let metric(value, label) = block(
  width: 100%,
  inset: 11pt,
  radius: 5pt,
  fill: paper,
  stroke: 0.6pt + rule,
)[
  #text(size: 20pt, weight: "bold", fill: accent)[#value]
  #v(2pt)
  #text(size: 8.5pt, fill: muted)[#label]
]
#let card(body) = block(
  width: 100%,
  inset: 12pt,
  radius: 5pt,
  fill: paper,
  stroke: 0.6pt + rule,
)[#body]
#let tag(value, color: accent) = box(
  inset: (x: 7pt, y: 3pt),
  radius: 10pt,
  fill: color.lighten(88%),
)[#text(size: 7.5pt, weight: "bold", fill: color)[#value]]
#let divider() = line(length: 100%, stroke: 0.7pt + rule)
#let page-head(section, title, intro: none) = [
  #eyebrow(section)
  #v(5pt)
  = #title
  #if intro != none [#text(size: 10.5pt, fill: muted)[#intro]]
  #v(8pt)
  #divider()
  #v(12pt)
]

// 1. Cover
#place(top + right, dx: 12mm, dy: -9mm)[
  #circle(radius: 38mm, fill: accent.lighten(12%))
]
#grid(
  columns: (0.84fr, 1.16fr),
  gutter: 12mm,
  align: top,
  [
    #eyebrow("IOS PRODUCT PORTFOLIO · 2026")
    #v(13mm)
    #text(size: 43pt, weight: "bold", fill: accent, tracking: 2pt)[WAVY]
    #v(5mm)
    #text(size: 22pt, weight: "bold")[하루 한 번의 선택이#linebreak()오늘의 흐름이 되다]
    #v(5mm)
    #text(size: 10.5pt, fill: muted)[
      사용자가 직접 제출한 한 개의 키워드로#linebreak()
      국가별 실시간 관심 순위를 만드는 iOS 앱
    ]
    #v(12mm)
    #metric("1 DAY", "사용자당 하루 한 번 제출")
    #v(5pt)
    #metric("10", "지원 언어")
    #v(5pt)
    #metric("iOS 17+", "SwiftUI 기반 iPhone 앱")
    #v(9mm)
    #text(size: 9pt, weight: "bold")[JaeHyun Lim]
    #linebreak()
    #link("https://github.com/acertainromance401/Trend")[github.com/acertainromance401/Trend]
  ],
  [
    #block(clip: true, radius: 9pt, stroke: 1pt + accent-soft)[
      #image("app-store-screenshots-6.5/WAVY-AppStore-01-One-Word.png", width: 100%)
    ]
  ],
)

#pagebreak()

// 2. Product
#page-head(
  "01 · PRODUCT",
  "검색량이 아니라, 사람의 선택을 본다",
  intro: "WAVY의 키워드는 검색어가 아니라 오늘의 관심사에 대한 한 표다.",
)
#grid(
  columns: (1fr, 1fr),
  gutter: 10mm,
  [
    == 문제
    기존 트렌드 서비스는 검색량과 뉴스 노출을 보여주지만, 사용자가 지금 가장 중요하게 생각하는 단 하나를 직접 묻지는 않는다.

    == 제품 가설
    입력을 키워드 하나로 줄이고 결과 열람을 제출 이후로 제한하면, 낮은 참여 비용과 명확한 보상을 동시에 만들 수 있다.

    #v(5pt)
    #card[
      #text(weight: "bold", fill: accent)[핵심 가치 제안]
      #v(4pt)
      하루에 한 번 관심사를 남기고, 같은 국가 사용자들의 오늘 순위를 확인한다.
    ]
  ],
  [
    == 설계 원칙
    + *하루 한 표* — iCloud 계정으로 중복 제출을 제한한다.
    + *참여 후 열람* — 제출이 순위 경험을 여는 행동이 된다.
    + *내 위치 강조* — 전체 순위 속에서 내 키워드를 즉시 찾는다.
    + *보수적 정규화* — 의미가 다른 단어를 임의로 합치지 않는다.
    + *가벼운 반복* — 피드와 소셜 기능 없이 매일 돌아올 이유를 만든다.
  ],
)
#v(12mm)
#eyebrow("CORE JOURNEY")
#v(5pt)
#grid(
  columns: (1fr, auto, 1fr, auto, 1fr, auto, 1fr),
  gutter: 5pt,
  align: horizon,
  card[*01*#linebreak()오늘의 질문],
  text(fill: accent, weight: "bold")[→],
  card[*02*#linebreak()키워드 제출],
  text(fill: accent, weight: "bold")[→],
  card[*03*#linebreak()내 순위 확인],
  text(fill: accent, weight: "bold")[→],
  card[*04*#linebreak()전체 흐름 탐색],
)
#v(12mm)
#grid(
  columns: (1fr, 1fr, 1fr),
  gutter: 6pt,
  metric("ONE WORD", "복잡한 작성 없이 즉시 참여"),
  metric("AFTER VOTE", "기여한 사용자에게 순위 공개"),
  metric("DAILY", "매일 새로 시작하는 관심도"),
)

#pagebreak()

// 3. Experience
#page-head(
  "02 · EXPERIENCE",
  "질문에서 결과까지, 두 화면으로 끝나는 경험",
  intro: "설명보다 행동이 먼저 보이도록 입력과 랭킹에만 집중했다.",
)
#grid(
  columns: (0.92fr, 1.08fr),
  gutter: 11mm,
  [
    #block(clip: true, radius: 7pt, stroke: 0.8pt + rule)[
      #image("app-store-screenshots-6.5/screenshot-2-6.5inch.png", width: 100%)
    ]
  ],
  [
    #eyebrow("INPUT")
    == 오늘의 관심사를 묻다
    큰 질문과 단일 입력창으로 사용자가 해야 할 일을 즉시 이해하게 했다. 제출이 하루 한 번이며 수정할 수 없다는 규칙은 행동 직전에 명시한다.

    #v(5pt)
    #tag("ONE ACTION") #h(4pt) #tag("LOW FRICTION", color: green)

    #v(14mm)
    #eyebrow("FEEDBACK")
    == 상태를 숨기지 않다
    빈 입력, 중복 제출, iCloud 미로그인, 네트워크 오류, 필터 거절을 각각 구분해 입력 화면에서 바로 설명한다.

    #v(14mm)
    #eyebrow("BRAND")
    == 파동을 최소한으로 표현하다
    선명한 인디고, 넓은 여백, 순위 숫자와 상승·하락 색상만으로 정보의 위계를 만든다.
  ],
)

#pagebreak()

// 4. Ranking
#page-head(
  "03 · RANKING",
  "숫자보다 먼저 보이는 ‘나의 위치’",
  intro: "전체 목록을 보여주기 전에 사용자의 선택과 현재 순위를 하나의 카드로 강조한다.",
)
#grid(
  columns: (1.08fr, 0.92fr),
  gutter: 11mm,
  [
    #block(clip: true, radius: 7pt, stroke: 0.8pt + rule)[
      #image("app-store-screenshots-6.5/screenshot-3-6.5inch.png", width: 100%)
    ]
  ],
  [
    == 정보 위계
    - `YOUR WAVE`에서 내 키워드와 `#순위`를 크게 표시
    - 전체 목록에서 별표로 내 항목을 다시 식별
    - 제출 횟수와 어제 대비 변동을 한 행에 정렬
    - 당겨서 새로고침으로 최신 집계를 조회

    #v(7mm)
    #card[
      #text(size: 8pt, fill: muted)[RANK MOVEMENT]
      #v(5pt)
      #text(size: 15pt, weight: "bold", fill: green)[▲ 상승]
      #h(12pt)
      #text(size: 15pt, weight: "bold", fill: coral)[▼ 하락]
      #v(5pt)
      #text(size: 10pt, fill: muted)[─ 유지  ·  ]
      #text(size: 10pt, weight: "bold", fill: accent)[● NEW]
    ]

    #v(9mm)
    == 결정 가능한 동률
    제출 수가 같으면 정규화된 키워드의 사전순으로 정렬해 모든 클라이언트가 동일한 순서를 계산한다.
  ],
)

#pagebreak()

// 5. Architecture
#page-head(
  "04 · ENGINEERING",
  "단순한 화면 뒤의 일관성 설계",
  intro: "SwiftUI 클라이언트가 CloudKit Public Database를 직접 사용하며, 상태와 인프라 책임을 분리했다.",
)
#grid(
  columns: (1fr, auto, 1.15fr, auto, 1fr),
  gutter: 6pt,
  align: horizon,
  card[#eyebrow("UI")#v(4pt)*SwiftUI Views*#linebreak()입력 · 랭킹 · 광고],
  text(size: 16pt, fill: accent)[→],
  card[#eyebrow("STATE")#v(4pt)*KeywordStore*#linebreak()규칙 · 캐시 · 순위],
  text(size: 16pt, fill: accent)[→],
  card[#eyebrow("DATA")#v(4pt)*CloudKitService*#linebreak()조회 · 저장 · 재시도],
)
#v(11mm)
#grid(
  columns: (1fr, 1fr),
  gutter: 10mm,
  [
    == 중복 제출 방지
    `DailySubmission` 레코드 ID를 사용자 ID와 날짜로 결정한다.

    #card[
      #text(size: 8pt, fill: muted)[RECORD ID]
      #v(4pt)
      #text(size: 9pt, fill: accent)[sub_\{userID\}_\{yyyy-MM-dd\}]
    ]

    같은 사용자가 같은 날 다시 생성하면 CloudKit 레코드 충돌이 발생하므로 재설치나 다른 기기에서도 제출 여부를 확인할 수 있다.

    == 오프라인 우선 화면
    UserDefaults 캐시로 화면을 먼저 구성하고, CloudKit 확인 결과로 상태를 보정한다. 조회 실패 시 기존 상태를 유지한다.
  ],
  [
    == 동시 집계 처리
    같은 국가·날짜의 `DailySubmission`을 모두 읽고 정규화 키워드별로 수를 세어 집계한다. 공유 레코드를 수정하지 않아 다른 사용자의 쓰기 권한과 충돌하지 않는다.

    == 정규화 파이프라인
    #card[
      앞뒤 공백 제거
      #text(fill: accent)[ → ]연속 공백 축소
      #text(fill: accent)[ → ]Unicode NFC
      #text(fill: accent)[ → ]소문자 변환
    ]

    == 순위 계산
    오늘과 어제의 국가별 집계를 가져와 클라이언트에서 현재 순위와 상승, 하락, 유지, 신규 상태를 계산한다.
  ],
)
#v(10mm)
#grid(
  columns: (1fr, 1fr, 1fr),
  gutter: 6pt,
  metric("SHA-256", "정규화 키워드 기반 레코드 키"),
  metric("5 RETRIES", "CloudKit optimistic concurrency"),
  metric("LOCAL FIRST", "빠른 재실행을 위한 상태 캐시"),
)

#pagebreak()

// 6. Delivery
#page-head(
  "05 · DELIVERY",
  "제품을 출시 가능한 형태로 마무리하다",
  intro: "기능 구현뿐 아니라 광고, 개인정보, 현지화, 프로젝트 재현성과 스토어 제출 자료까지 하나의 범위로 관리했다.",
)
#grid(
  columns: (1fr, 1fr),
  gutter: 10mm,
  [
    == 플랫폼과 서비스
    #table(
      columns: (0.78fr, 1.22fr),
      inset: 7pt,
      stroke: 0.5pt + rule,
      [*영역*], [*구성*],
      [UI], [SwiftUI · iOS 17+],
      [상태], [Combine `ObservableObject`],
      [데이터], [CloudKit Public Database],
      [캐시], [UserDefaults],
      [광고], [Google Mobile Ads SDK],
      [프로젝트], [XcodeGen · Swift Package Manager],
    )

    == 배포 준비
    - App Tracking Transparency 권한 흐름
    - Privacy Manifest와 공개 개인정보처리방침
    - App Store 설명, 키워드, 심사 노트
    - 스크린샷 전용 더미 데이터 모드
    - generic iOS 명령행 빌드 검증
  ],
  [
    == 10개 언어
    한국어를 기본 언어로 영어, 일본어, 중국어 간체, 스페인어, 프랑스어, 독일어, 포르투갈어(브라질), 러시아어, 아랍어 리소스를 제공한다.

    #v(5pt)
    #grid(
      columns: (1fr, 1fr, 1fr, 1fr, 1fr),
      gutter: 4pt,
      tag("KO"), tag("EN"), tag("JA"), tag("ZH"), tag("ES"),
      tag("FR"), tag("DE"), tag("PT"), tag("RU"), tag("AR"),
    )

    == 개인정보 최소화
    이름, 이메일, 전화번호를 계정 정보로 수집하지 않는다. iCloud 사용자 레코드 ID는 일일 제출 제한에, 국가 코드는 국가별 집계에 사용한다.

    == 문서화
    제품 명세, 아키텍처, 개발, CloudKit, 운영·출시 문서를 분리해 구현과 운영 판단의 근거를 남겼다.
  ],
)
#v(12mm)
#card[
  #eyebrow("VALIDATION")
  #v(5pt)
  #grid(
    columns: (1fr, 1fr, 1fr),
    gutter: 10pt,
    [*BUILD*#linebreak()generic iOS 성공],
    [*DOCS*#linebreak()Markdown 진단 0건],
    [*LINKS*#linebreak()내부 참조 검증],
  )
]

#pagebreak()

// 7. Retrospective
#page-head(
  "06 · RETROSPECTIVE",
  "작게 시작하되, 한계를 숨기지 않는 제품",
  intro: "현재 구조의 장점과 운영 위험을 함께 문서화해 다음 기술 선택의 기준을 만들었다.",
)
#grid(
  columns: (1fr, 1fr),
  gutter: 10mm,
  [
    == 구현에서 얻은 것
    + *행동 중심의 범위 설정* — 입력과 결과 사이의 거리를 최소화했다.
    + *결정적 식별자* — 단순한 CloudKit 모델에서도 중복 제출을 방어했다.
    + *명시적 실패 상태* — iCloud, 네트워크, 필터 오류를 사용자 행동과 연결했다.
    + *운영까지 포함한 완성도* — 현지화, 광고, 개인정보, 스토어 자료를 코드와 함께 관리했다.
  ],
  [
    == 확인된 한계
    - 클라이언트가 원본 제출을 집계하므로 대규모 사용자를 위한 서버 집계가 없다.
    - 클라이언트 직접 쓰기는 변조 방지의 강한 경계가 아니다.
    - 신고·차단 및 운영자 검토 도구가 아직 없다.
    - 국가·날짜당 200건 이후 페이지네이션이 없다.
    - 자동화 테스트 타깃이 아직 없다.
  ],
)
#v(12mm)
== 다음 단계
#grid(
  columns: (1fr, 1fr, 1fr),
  gutter: 6pt,
  card[#eyebrow("01 · TRUST")#v(4pt)*서버 검증*#linebreak()서버 집계 · App Attest · rate limit],
  card[#eyebrow("02 · SAFETY")#v(4pt)*콘텐츠 운영*#linebreak()인앱 신고 · 임시 숨김 · 검토 도구],
  card[#eyebrow("03 · SCALE")#v(4pt)*확장성*#linebreak()페이지네이션 · 테스트 · 관측 지표],
)
#v(18mm)
#align(center)[
  #text(size: 26pt, weight: "bold", fill: accent)[SEE WHAT'S MOVING.]
  #v(4pt)
  #text(size: 11pt, fill: muted)[하루 한 번, 당신의 관심이 오늘의 흐름이 됩니다.]
  #v(10mm)
  #divider()
  #v(7mm)
  #text(size: 9pt, weight: "bold")[WAVY · iOS Product Portfolio]
  #linebreak()
  #link("https://github.com/acertainromance401/Trend")[github.com/acertainromance401/Trend]
]