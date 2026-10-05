import SwiftUI
import CloudKit

private enum AppTab: String, CaseIterable, Identifiable {
    case today, ranking, globe, history, personal
    var id: String { rawValue }

    var title: LocalizedStringKey {
        switch self {
        case .today: "오늘"
        case .ranking: "랭킹"
        case .globe: "지구"
        case .history: "히스토리"
        case .personal: "내 기록"
        }
    }

    var icon: String {
        switch self {
        case .today: "square.and.pencil"
        case .ranking: "chart.bar.xaxis"
        case .globe: "globe.asia.australia"
        case .history: "chart.xyaxis.line"
        case .personal: "clock.arrow.circlepath"
        }
    }
}

struct ContentView: View {
    @EnvironmentObject private var store: KeywordStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var selectedTab: AppTab
    @State private var keyboardVisible = false

    init() {
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "-uiTab"), arguments.indices.contains(index + 1),
           let tab = AppTab(rawValue: arguments[index + 1]) {
            _selectedTab = State(initialValue: tab)
        } else {
            _selectedTab = State(initialValue: KeywordStore.isRankingScreenshotMode ? .ranking : .today)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            tabContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
            if !keyboardVisible {
                bottomDock
                    .frame(maxWidth: 680)
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 8)
                    .frame(maxWidth: .infinity)
                    .background(WavyColors.background)
            }
        }
        .background(WavyColors.background.ignoresSafeArea())
        .tint(WavyColors.primary)
        .task { await store.refreshFromCloud() }
        .onChange(of: store.hasSubmittedToday) { previous, submitted in
            if !previous && submitted && selectedTab == .today { selectedTab = .ranking }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await store.refreshFromCloud() } }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in keyboardVisible = true }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in keyboardVisible = false }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            Task { await store.refreshFromCloud() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .CKAccountChanged)) { _ in
            store.accountDidChange()
            Task { await store.refreshFromCloud() }
        }
    }

    /// 하단 탭에 별도 높이를 할당해 내부 ScrollView의 끝이 탭 아래에 가려지지 않게 한다.
    private var tabContent: some View {
        TabView(selection: $selectedTab) {
            Group {
                if store.hasSubmittedToday {
                    submittedToday
                } else {
                    TodayInputView()
                }
            }
            .tabItem { Label("오늘", systemImage: AppTab.today.icon) }
            .tag(AppTab.today)
            .toolbar(.hidden, for: .tabBar)

            Group {
                if store.hasSubmittedToday {
                    RankingView()
                } else {
                    lockedRankingContent
                }
            }
            .tabItem { Label("랭킹", systemImage: AppTab.ranking.icon) }
            .tag(AppTab.ranking)
            .toolbar(.hidden, for: .tabBar)

            Group {
                if store.hasSubmittedToday {
                    GlobeView()
                } else {
                    lockedRankingContent
                }
            }
            .tabItem { Label("지구", systemImage: AppTab.globe.icon) }
            .tag(AppTab.globe)
            .toolbar(.hidden, for: .tabBar)

            Group {
                if store.hasSubmittedToday {
                    TrendHistoryView()
                } else {
                    lockedRankingContent
                }
            }
                .tabItem { Label("히스토리", systemImage: AppTab.history.icon) }
                .tag(AppTab.history)
                .toolbar(.hidden, for: .tabBar)

            Group {
                if store.hasSubmittedToday {
                    PersonalHistoryView()
                } else {
                    lockedRankingContent
                }
            }
                .tabItem { Label("내 기록", systemImage: AppTab.personal.icon) }
                .tag(AppTab.personal)
                .toolbar(.hidden, for: .tabBar)
        }
    }

    private var lockedRankingContent: some View {
        ContentUnavailableView {
            Label("TODAY'S WAVE", systemImage: "lock")
        } description: {
            Text("순위를 확인하려면 오늘의 관심사를 먼저 남겨주세요.")
        } actions: {
            Button("관심사 남기기") { selectedTab = .today }
                .buttonStyle(.borderedProminent)
                .tint(WavyColors.primaryFill)
        }
        .background(WavyColors.background)
    }

    private var bottomDock: some View {
        VStack(spacing: 8) {
        HStack(spacing: 2) {
            ForEach(AppTab.allCases) { tab in
                Button {
                    selectedTab = tab
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: tab.icon)
                            .font(.title3.weight(selectedTab == tab ? .semibold : .regular))
                        if !dynamicTypeSize.isAccessibilitySize {
                            Text(tab.title)
                                .font(.caption2.weight(.semibold))
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .foregroundStyle(selectedTab == tab ? WavyColors.primary : WavyColors.secondaryText)
                    .frame(maxWidth: .infinity, minHeight: 62)
                    .background(selectedTab == tab ? WavyColors.primary.opacity(0.1) : .clear, in: Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(tab.title))
                .accessibilityAddTraits(selectedTab == tab ? .isSelected : [])
                .accessibilityIdentifier("tab.\(tab.rawValue)")
            }
        }
        .padding(6)
        .background(WavyColors.card, in: Capsule())
        .overlay(Capsule().strokeBorder(WavyColors.primary.opacity(0.14), lineWidth: 1))
        .shadow(color: .black.opacity(0.06), radius: 12, x: 0, y: 4)
        if dynamicTypeSize.isAccessibilitySize {
            Text(selectedTab.title)
                .font(.headline)
                .foregroundStyle(WavyColors.primary)
                .multilineTextAlignment(.center)
                .accessibilityHidden(true)
        }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: selectedTab)
    }

    private var submittedToday: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                WavyPageHeader(title: "오늘의 관심사")
                VStack(alignment: .leading, spacing: 20) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(WavyColors.primary)
                    Text(verbatim: store.todaysKeywordDisplay ?? "")
                        .font(.largeTitle.weight(.bold))
                        .foregroundStyle(WavyColors.text)
                    Text(Date(), format: .dateTime.year().month().day())
                        .font(.subheadline)
                        .foregroundStyle(WavyColors.secondaryText)
                    Divider()
                    Text("하루 한번만 입력 가능하며 수정은 불가능 합니다")
                        .font(.footnote)
                        .foregroundStyle(WavyColors.secondaryText)
                }
                .padding(24)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(WavyColors.card, in: RoundedRectangle(cornerRadius: 24))
                Button { selectedTab = .ranking } label: {
                    Label("랭킹", systemImage: "arrow.right")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.borderedProminent)
                .tint(WavyColors.primaryFill)
            }
            .padding(24)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .background(WavyColors.background)
    }
}

struct WavyPageHeader: View {
    let title: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(verbatim: "WAVY")
                    .font(.caption.weight(.semibold))
                    .kerning(3)
                    .foregroundStyle(WavyColors.primary)
                Spacer()
                WavyInformationButton()
            }
            Text(title)
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(WavyColors.text)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
        }
    }
}

struct WavyInformationButton: View {
    @Environment(\.adConsent) private var adConsent
    @State private var isPresented = false

    var body: some View {
        Button { isPresented = true } label: {
            Image(systemName: "info.circle")
                .font(.title3)
                .frame(minWidth: 44, minHeight: 44)
        }
        .accessibilityLabel(Text("정보"))
        .accessibilityIdentifier("app.information")
        .sheet(isPresented: $isPresented) {
            NavigationStack {
                List {
                    Section {
                        Link(destination: URL(string: "https://acertainromance401.github.io/Trend/privacy-policy.html")!) {
                            Label("개인정보 처리방침", systemImage: "hand.raised").frame(minHeight: 44)
                        }
                        .accessibilityIdentifier("app.privacy")
                        Link(destination: URL(string: "https://github.com/acertainromance401/Trend/issues")!) {
                            Label("문의 및 신고", systemImage: "envelope").frame(minHeight: 44)
                        }
                        .accessibilityIdentifier("app.support")
                        if let adConsent {
                            AdPrivacyControls(consent: adConsent)
                        }
                    }
                    Section {
                        Text("기기 지역 설정을 기준으로 집계합니다.")
                        Text("하루 한번만 입력 가능하며 수정은 불가능 합니다")
                        Text(verbatim: "WAVY \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") (\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""))")
                            .font(.footnote).foregroundStyle(WavyColors.secondaryText)
                    }
                }
                .navigationTitle("정보")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("닫기") { isPresented = false }
                            .accessibilityIdentifier("app.information.close")
                    }
                }
            }
            .tint(WavyColors.primary)
            .presentationDetents([.medium, .large])
        }
    }
}

/// 접근성 글자 크기에서는 내용을 세로로 재배치하며, 텍스트 크기를 강제로 축소하지 않는다.
struct WavyAdaptiveStack<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    var spacing: CGFloat = 12
    @ViewBuilder var content: () -> Content

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: spacing))
            : AnyLayout(HStackLayout(alignment: .top, spacing: spacing))
        layout { content() }
    }
}

#Preview {
    ContentView().environmentObject(KeywordStore())
}
