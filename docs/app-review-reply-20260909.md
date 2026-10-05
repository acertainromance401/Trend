# App Review 회신 초안 — Guideline 4.2

대상: Submission ID **53da192b-2c9b-4091-87df-21db679c52d7**, 2026-09-08 심사, WAVY 1.0 (11).

**발송하지 않은 이전 시점의 초안이다.** 이후 빌드 12 업로드 및 UMP 빌드 13 로컬 작업이 진행됐으므로 아래 A/B의 빌드·업로드 상태를 그대로 발송하지 않는다. 최신 상태는 [deployment-status-20260909.md](deployment-status-20260909.md)를 따른다. 2026-09-09 위임에 따라 [app-store-metadata-20260909.json](app-store-metadata-20260909.json)의 심사 메모는 실제 저장했지만, 별도 심사 메시지 회신은 보내지 않았다. 빌드·스크린샷 교체는 사용자가 담당한다.

## A. 현재 상태에서 보낼 수 있는 진행 회신

Subject: WAVY-Today's Wave — Guideline 4.2 update

Hello App Review Team,

Thank you for reviewing WAVY-Today's Wave and explaining the concern under Guideline 4.2. I understand that the issue is the app's practical usefulness and the amount of content available, not only its visual design.

I have prepared a local update, version 1.0.0 (build 12), with additional functionality:

- Weekly, monthly, and yearly regional history, with keyword search, submission-count charts, and per-keyword details.
- A personal submission history that can be explored by week, month, and year.
- A collection of retained liked keywords across all dates and regions, with search and period filters. Canceled likes are not retained.
- Four persistent navigation tabs, larger-text layouts, system appearance support, and in-app privacy and support links.

The candidate has passed local automated checks and has been built and installed on a physical iPhone. Navigation, larger text, and liked-keyword flows were also tested in iPhone compatibility mode on an iPad Air 11-inch (M3) simulator. Updated screenshots have been prepared from the actual app UI and explicitly identify illustrative preview data.

Build 12 has not yet been uploaded or submitted for review; the currently reviewed build 11 does not contain these changes. I am completing the production-content and release-readiness checks before resubmission. I recognize that adding screens alone does not resolve the concern if useful content is still unavailable to a new user.

Thank you for the guidance.

Best regards,
JaeHyun Lim

## B. 빌드 업로드·필수 점검·재심 제출을 실제로 마친 뒤 사용할 회신

**지금 발송하면 안 된다.** 다음을 모두 확인한 뒤 실제 제출 빌드 번호에 맞춰 사용한다.

- [ ] 4.2의 실제 콘텐츠·첫날/반복 사용 가치 확인
- [ ] UGC 신고·차단·처리 및 개인정보·광고 운영의 남은 항목 처리
- [ ] Production을 사용하는 TestFlight 버전 검증
- [ ] 새 설명·이미지 반영 및 기존 영상 정합성 확인
- [ ] 최신 빌드 업로드·선택·재심 제출 완료

Subject: WAVY-Today's Wave — Updated functionality for Guideline 4.2

Hello App Review Team,

Thank you for your feedback on submission 53da192b-2c9b-4091-87df-21db679c52d7. I have revised WAVY-Today's Wave beyond its original daily-ranking experience and submitted version 1.0.0 (build 12) for review.

The update adds the following ongoing uses:

1. **Regional history:** Users can explore weekly, monthly, and yearly keyword submissions, search the available keywords, and open a keyword's daily or monthly submission-count chart.
2. **Personal history:** Users can revisit their own submitted interests by week, month, and year rather than only seeing the current day's entry.
3. **Liked-keyword collection:** Users can return to retained likes across all dates and regions, search them, and filter by period. Canceled likes are not included.

To review these features:

- Open **History** and choose **Week**, **Month**, or **Year**. Search for an available keyword and tap it for details. Before today's submission, this tab shows records through yesterday.
- On a device signed in to iCloud, submit one keyword in **Today** to open **Rankings**. Submission counts and likes are separate; the ranking is for the device's region and local date.
- Tap a keyword's heart, then open **My log → Liked keywords**. The new like appears in **All time** and can be found using search or **By period**.
- Open **My log → My submissions** to explore the user's daily entries by period.

Personal lists begin empty for a new iCloud user and grow through that user's activity. Community history reflects actual stored participation; the app does not fabricate activity to fill empty periods. The refreshed store screenshots show the actual interface with clearly labeled illustrative data, rather than claiming those sample counts are live usage figures.

The app also includes four persistent navigation tabs, layouts for larger text, system light and dark appearance, and accessible privacy and support links. It remains an iPhone app; the review-device checks used iPhone compatibility mode on an iPad Air 11-inch (M3) simulator.

I appreciate your reconsideration of the updated functionality and user experience.

Best regards,
JaeHyun Lim

## 작성 원칙

- 업로드하지 않았는데 “업로드/재제출 완료”라고 쓰지 않는다. B는 실제 완료 후에만 사용한다.
- 기능 개수나 디자인 개선만으로 “4.2를 완전히 충족했다”고 단정하지 않는다.
- 실제 이용자 수·콘텐츠 양·신고 운영·27 베타 테스트 성과를 만들어 넣지 않는다.
- 테스트 환경과 실제 심사 기기를 혼동하지 않는다. iPad 테스트는 Simulator의 iPhone 호환 모드다.
- 개인정보/지원 링크를 전체 신고·사용자 차단 기능이라고 설명하지 않는다.
