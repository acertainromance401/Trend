import Charts
import SwiftUI

struct TrendHistoryView: View {
    @EnvironmentObject private var store: KeywordStore
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var history = TrendHistoryStore()
    @State private var period: TrendPeriod = .week
    @State private var anchor = Date()
    @State private var now = Date()
    @State private var search = ""
    @FocusState private var isSearchFocused: Bool
    @State private var selectedKeyword: TrendHistoryKeyword?

    private var window: TrendWindow { TrendWindow(period: period, anchor: anchor) }
    private var cutoff: Date {
        // 오늘의 순위를 제출 전에 우회해서 볼 수 없도록, 과거 기록만 공개한다.
        store.hasSubmittedToday ? now : window.calendar.startOfDay(for: now).addingTimeInterval(-1)
    }
    private var requestKey: String { "\(window.id)_\(window.dayKey(cutoff))_\(store.countryCode)" }
    private var regionName: String { Locale.current.localizedString(forRegionCode: store.countryCode) ?? store.countryCode }
    private var matchingKeywords: [TrendHistoryKeyword] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return (history.snapshot?.keywords ?? []).filter {
            query.isEmpty || $0.display.localizedStandardContains(query) || $0.normalized.localizedStandardContains(KeywordNormalizer.normalize(query))
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                WavyPageHeader(title: "전체 키워드 히스토리")

                HistoryPeriodControls(period: $period, anchor: $anchor, now: now, idPrefix: "history")

                VStack(alignment: .leading, spacing: 6) {
                    Label(regionName, systemImage: "globe.asia.australia")
                        .font(.subheadline.weight(.medium))
                    Text("기기 지역 설정을 기준으로 집계합니다.")
                        .font(.caption)
                    Text("주간은 월요일부터 일요일까지입니다.")
                        .font(.caption)
                    if !store.hasSubmittedToday && window.contains(now) {
                        Text("오늘의 기록은 관심사를 남긴 뒤 확인할 수 있어요.")
                            .font(.caption)
                            .foregroundStyle(WavyColors.primary)
                    }
                    if KeywordStore.isScreenshotMode {
                        Text("미리보기 데이터")
                            .font(.caption)
                            .foregroundStyle(WavyColors.primary)
                    }
                }
                .foregroundStyle(WavyColors.secondaryText)

                if history.isLoading && history.snapshot == nil {
                    ProgressView("불러오는 중")
                        .frame(maxWidth: .infinity, minHeight: 180)
                } else if history.loadFailed && history.snapshot == nil {
                    ContentUnavailableView {
                        Label("기록을 불러오지 못했어요.", systemImage: "wifi.exclamationmark")
                    } description: {
                        Text("아래로 당겨 다시 시도해주세요.")
                    } actions: {
                        Button("다시 시도") { Task { await reload(force: true) } }
                            .buttonStyle(.bordered)
                    }
                } else if let snapshot = history.snapshot {
                    if history.loadFailed {
                        Text("일부 데이터를 갱신하지 못했어요. 마지막으로 불러온 내용을 표시합니다.")
                            .font(.footnote)
                            .foregroundStyle(WavyColors.falling)
                    }
                    snapshotContent(snapshot)
                }

                if history.snapshot != nil {
                    Text("목록 끝")
                        .font(.caption)
                        .foregroundStyle(WavyColors.secondaryText)
                        .frame(maxWidth: .infinity, minHeight: 28)
                        .accessibilityIdentifier("history.end")
                }
            }
            .padding(24)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .background(WavyColors.background)
        .scrollDismissesKeyboard(.immediately)
        .task(id: requestKey) { await reload() }
        .refreshable { await reload(force: true) }
        .onChange(of: scenePhase) { _, phase in if phase == .active { now = Date() } }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in now = Date() }
        .sheet(item: $selectedKeyword) { keyword in
            if let snapshot = history.snapshot {
                KeywordHistoryDetail(keyword: keyword, snapshot: snapshot)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    @ViewBuilder
    private func snapshotContent(_ snapshot: TrendHistorySnapshot) -> some View {
        if snapshot.keywords.isEmpty {
            ContentUnavailableView {
                Label("기록이 아직 없어요.", systemImage: "chart.xyaxis.line")
            } description: {
                Text("다른 기간을 선택해보세요.")
            }
        } else {
            WavyAdaptiveStack(spacing: 16) {
                statistic("전체 입력", value: snapshot.totalCount)
                statistic("키워드 종류", value: snapshot.keywords.count)
            }
            .padding(20)
            .frame(maxWidth: .infinity)
            .background(WavyColors.card, in: RoundedRectangle(cornerRadius: 20))

            VStack(alignment: .leading, spacing: 16) {
                Text("전체 키워드 입력 추이").font(.headline)
                    .accessibilityIdentifier("history.chart.title")
                Text("이 지역에서 모든 키워드가 입력된 횟수입니다. 순위나 좋아요 수가 아닙니다.")
                    .font(.footnote)
                    .foregroundStyle(WavyColors.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("history.chart.explanation")
                Text(verbatim: String(
                    format: NSLocalizedString("history_data_through_format", comment: "데이터 기준일"),
                    min(snapshot.cutoff, snapshot.window.end.addingTimeInterval(-1)).formatted(date: .abbreviated, time: .omitted)
                ))
                .font(.caption)
                .foregroundStyle(WavyColors.secondaryText)
                TrendTimelineChart(points: snapshot.points(), window: snapshot.window)
            }
            .padding(20)
            .background(WavyColors.card, in: RoundedRectangle(cornerRadius: 20))

            VStack(alignment: .leading, spacing: 12) {
                WavyAdaptiveStack(spacing: 8) {
                    Text("전체 키워드").font(.headline)
                    Spacer()
                    Text("입력 횟수")
                        .font(.caption)
                        .foregroundStyle(WavyColors.secondaryText)
                }
                Text("입력 추이 및 날짜별 횟수")
                    .font(.caption)
                    .foregroundStyle(WavyColors.secondaryText)
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundStyle(WavyColors.secondaryText)
                    TextField("키워드 검색", text: $search)
                        .focused($isSearchFocused)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .accessibilityIdentifier("history.search")
                    if !search.isEmpty {
                        Button { search = "" } label: {
                            Image(systemName: "xmark.circle.fill").frame(width: 44, height: 44)
                        }
                        .accessibilityLabel(Text("검색 지우기"))
                        .accessibilityIdentifier("history.clearSearch")
                    }
                }
                .padding(.horizontal, 14)
                .frame(minHeight: 48)
                .background(WavyColors.card, in: RoundedRectangle(cornerRadius: 14))
            }

            if matchingKeywords.isEmpty {
                Text("검색 결과가 없어요.")
                    .font(.subheadline)
                    .foregroundStyle(WavyColors.secondaryText)
                    .frame(maxWidth: .infinity, minHeight: 80)
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(matchingKeywords) { item in
                        Button {
                            isSearchFocused = false
                            selectedKeyword = item
                        } label: {
                            HStack(alignment: .firstTextBaseline, spacing: 12) {
                                Text(item.rank, format: .number)
                                    .font(.headline)
                                    .foregroundStyle(item.rank <= 3 ? WavyColors.primary : WavyColors.secondaryText)
                                    .frame(minWidth: 26, alignment: .leading)
                                Text(verbatim: item.display)
                                    .font(.body.weight(.medium))
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Text(item.count, format: .number)
                                    .font(.subheadline.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(WavyColors.primary)
                                Image(systemName: "chevron.forward")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(WavyColors.secondaryText)
                            }
                            .foregroundStyle(WavyColors.text)
                            .padding(.vertical, 18)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("history.keyword.\(item.normalized)")
                        if item.id != matchingKeywords.last?.id { Divider() }
                    }
                }
            }
        }
    }

    private func statistic(_ title: LocalizedStringKey, value: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.caption).foregroundStyle(WavyColors.secondaryText)
            Text(value, format: .number)
                .font(.title2.weight(.bold))
                .foregroundStyle(WavyColors.text)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func reload(force: Bool = false) async {
        await history.load(window: window, countryCode: store.countryCode, cutoff: cutoff, force: force, preview: KeywordStore.isScreenshotMode)
    }
}

private struct TrendTimelineChart: View {
    let points: [TrendChartPoint]
    let window: TrendWindow
    @State private var selectedDate: Date?
    @ScaledMetric(relativeTo: .body) private var chartHeight: CGFloat = 170

    private var maximum: Int { max(2, points.map(\.count).max() ?? 0) }
    private var selectedPoint: TrendChartPoint? {
        guard let selectedDate else { return nil }
        let key = window.bucketKey(for: window.dayKey(selectedDate))
        return points.first { window.bucketKey(for: window.dayKey($0.date)) == key }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(window.period == .year
                 ? LocalizedStringKey("막대 하나는 한 달 동안의 입력 횟수입니다.")
                 : LocalizedStringKey("막대 하나는 하루 동안의 입력 횟수입니다."))
                .font(.caption)
                .foregroundStyle(WavyColors.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Text("입력 횟수")
                .font(.caption.weight(.medium))
                .foregroundStyle(WavyColors.secondaryText)
            Chart(points) { point in
                BarMark(
                    x: .value(NSLocalizedString("날짜", comment: "차트 날짜 축"), point.date, unit: window.period == .year ? .month : .day),
                    y: .value(NSLocalizedString("입력 횟수", comment: "차트 입력 횟수 축"), point.count)
                )
                .foregroundStyle(WavyColors.primary.opacity(selectedPoint == nil || selectedPoint?.id == point.id ? 0.85 : 0.35))
                .cornerRadius(3)
                .accessibilityLabel(Text(point.date, format: window.period == .year ? .dateTime.year().month() : .dateTime.month().day()))
                .accessibilityValue(Text(verbatim: inputCount(point.count)))
            }
            .chartYScale(domain: 0...maximum)
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) {
                    AxisValueLabel(format: window.period == .year ? Date.FormatStyle.dateTime.month(.abbreviated) : Date.FormatStyle.dateTime.month().day())
                }
            }
            .chartYAxis {
                AxisMarks(values: [0, maximum / 2, maximum]) {
                    AxisGridLine().foregroundStyle(WavyColors.secondaryText.opacity(0.15))
                    AxisValueLabel()
                }
            }
            .chartXAxisLabel(position: .bottom, alignment: .trailing) { Text("날짜") }
            .chartXSelection(value: $selectedDate)
            .chartGesture { proxy in
                // 탭만 차트가 받고 세로 드래그는 상위 ScrollView로 전달한다.
                SpatialTapGesture().onEnded { value in proxy.selectXValue(at: value.location.x) }
            }
            .environment(\.calendar, window.calendar)
            .environment(\.timeZone, window.calendar.timeZone)
            .frame(height: min(chartHeight, 340))
            .accessibilityIdentifier("history.chart.plot")

            if let point = selectedPoint {
                WavyAdaptiveStack(spacing: 8) {
                    Text(point.date, format: window.period == .year ? .dateTime.year().month() : .dateTime.month().day())
                    Spacer(minLength: 4)
                    Text(verbatim: inputCount(point.count))
                        .fontWeight(.semibold)
                        .accessibilityIdentifier("history.chart.selectedCount")
                }
                .font(.caption)
                .foregroundStyle(WavyColors.primary)
            } else {
                Text("막대를 누르면 정확한 횟수를 볼 수 있어요.")
                    .font(.caption)
                    .foregroundStyle(WavyColors.secondaryText)
                    .accessibilityIdentifier("history.chart.hint")
            }
        }
        .onChange(of: window) { _, _ in selectedDate = nil }
    }

    private func inputCount(_ count: Int) -> String {
        String(format: NSLocalizedString("input_count_format", comment: "입력 횟수"), count.formatted())
    }
}

private struct HistoryDateRows: View {
    let snapshot: TrendHistorySnapshot
    let keyword: TrendHistoryKeyword

    var body: some View {
        ForEach(snapshot.points(for: keyword.normalized)) { point in
            HStack {
                Text(point.date, format: snapshot.window.period == .year ? .dateTime.year().month() : .dateTime.month().day())
                Spacer()
                Text(verbatim: String(format: NSLocalizedString("input_count_format", comment: "입력 횟수"), point.count.formatted()))
            }
            .font(.subheadline)
            .padding(.vertical, 8)
        }
    }
}

private struct KeywordHistoryDetail: View {
    @Environment(\.dismiss) private var dismiss
    let keyword: TrendHistoryKeyword
    let snapshot: TrendHistorySnapshot

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text(verbatim: keyword.display).font(.largeTitle.weight(.bold))
                    Text(verbatim: snapshot.window.title())
                        .font(.subheadline).foregroundStyle(WavyColors.secondaryText)
                    Text(verbatim: String(format: NSLocalizedString("input_count_format", comment: "기간 입력 횟수"), keyword.count.formatted()))
                        .font(.headline).foregroundStyle(WavyColors.primary)
                    Text("이 키워드가 입력된 횟수만 보여줍니다. 순위 변화 그래프가 아닙니다.")
                        .font(.footnote)
                        .foregroundStyle(WavyColors.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    TrendTimelineChart(points: snapshot.points(for: keyword.normalized), window: snapshot.window)
                    DisclosureGroup("날짜별 기록") {
                        HistoryDateRows(snapshot: snapshot, keyword: keyword)
                    }
                }
                .padding(24)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            .background(WavyColors.background)
            .navigationTitle("키워드 입력 추이")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("닫기") { dismiss() }
                        .accessibilityIdentifier("history.detail.close")
                }
            }
        }
        .tint(WavyColors.primary)
    }
}

struct PersonalHistoryView: View {
    @EnvironmentObject private var store: KeywordStore
    @Environment(\.scenePhase) private var scenePhase
    @State private var showsLikes = ProcessInfo.processInfo.arguments.contains("-uiPersonalLikes")
    @State private var likesAllTime = true
    @State private var likesPeriod: TrendPeriod = .month
    @State private var likesAnchor = Date()
    @State private var likesSearch = ""
    @FocusState private var searchFocused: Bool
    @State private var period: TrendPeriod = .month
    @State private var anchor = Date()
    @State private var now = Date()

    private var window: TrendWindow { TrendWindow(period: period, anchor: anchor) }
    private var snapshot: PersonalHistorySnapshot {
        PersonalHistorySnapshot(entries: store.personalHistory, window: window, cutoff: now)
    }
    private var likedSnapshot: PersonalLikeSnapshot {
        PersonalLikeSnapshot(
            entries: store.personalLikes,
            window: likesAllTime ? nil : TrendWindow(period: likesPeriod, anchor: likesAnchor),
            cutoff: now, search: likesSearch
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                WavyPageHeader(title: "MY HISTORY")
                modeSelector
                if showsLikes {
                    likesContent
                } else {
                    submissionsContent
                }
                if KeywordStore.isScreenshotMode {
                    Text("미리보기 데이터").font(.caption).foregroundStyle(WavyColors.primary)
                }
            }
            .padding(24)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .background(WavyColors.background)
        .scrollDismissesKeyboard(.immediately)
        .task(id: showsLikes) { await reloadPersonal() }
        .refreshable {
            now = Date()
            await reloadPersonal()
        }
        .onChange(of: showsLikes) { _, _ in searchFocused = false; now = Date() }
        .onChange(of: store.personalLikes) { _, _ in now = Date() }
        .onAppear { now = Date() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { now = Date(); Task { await reloadPersonal() } }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in now = Date() }
    }

    private var modeSelector: some View {
        WavyAdaptiveStack(spacing: 8) {
            modeButton("입력 기록", likes: false, icon: "square.and.pencil")
            modeButton("좋아요한 키워드", likes: true, icon: "heart")
        }
    }

    private func modeButton(_ title: LocalizedStringKey, likes: Bool, icon: String) -> some View {
        Button { showsLikes = likes } label: {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, minHeight: 48)
                .foregroundStyle(showsLikes == likes ? .white : WavyColors.text)
                .background(showsLikes == likes ? WavyColors.primaryFill : WavyColors.card, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(showsLikes == likes ? .isSelected : [])
        .accessibilityIdentifier(likes ? "personal.mode.likes" : "personal.mode.submissions")
    }

    @ViewBuilder
    private var submissionsContent: some View {
        HistoryPeriodControls(period: $period, anchor: $anchor, now: now, idPrefix: "personal")
        VStack(alignment: .leading, spacing: 6) {
            Text("선택한 기간에 내가 남긴 관심사만 표시합니다.").font(.subheadline)
            if period == .week { Text("주간은 월요일부터 일요일까지입니다.").font(.caption) }
        }
        .foregroundStyle(WavyColors.secondaryText)
        if store.isLoadingHistory && store.personalHistory.isEmpty {
            ProgressView("불러오는 중").frame(maxWidth: .infinity, minHeight: 160)
        } else if store.historyLoadFailed && store.personalHistory.isEmpty {
            ContentUnavailableView {
                Label("기록을 불러오지 못했어요.", systemImage: "wifi.exclamationmark")
            } actions: {
                Button("다시 시도") { Task { await store.loadHistory() } }
            }
        } else {
            if store.historyLoadFailed { refreshWarning }
            recordsContent(snapshot)
        }
    }

    @ViewBuilder
    private var likesContent: some View {
        WavyAdaptiveStack(spacing: 8) {
            scopeButton("전체 기간", allTime: true)
            scopeButton("기간별", allTime: false)
        }
        if !likesAllTime {
            HistoryPeriodControls(period: $likesPeriod, anchor: $likesAnchor, now: now, idPrefix: "personal.likes")
        }
        Text("좋아요한 날짜를 기준으로 모든 지역의 기록을 보여줍니다. 취소한 좋아요는 남지 않습니다.")
            .font(.footnote)
            .foregroundStyle(WavyColors.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
        if store.isLoadingPersonalLikes && store.personalLikes.isEmpty {
            ProgressView("불러오는 중").frame(maxWidth: .infinity, minHeight: 160)
        } else if store.personalLikesLoadFailed && store.personalLikes.isEmpty {
            ContentUnavailableView {
                Label("좋아요를 불러오지 못했어요.", systemImage: "wifi.exclamationmark")
            } actions: {
                Button("다시 시도") { Task { await store.loadPersonalLikes() } }
            }
        } else {
            if store.personalLikesLoadFailed { refreshWarning }
            WavyAdaptiveStack(spacing: 16) {
                statistic("좋아요 기록", value: likedSnapshot.entries.count, id: "personal.likes.total")
                statistic("키워드 종류", value: likedSnapshot.keywordCount, id: "personal.likes.keywordCount")
            }
            .padding(20)
            .background(WavyColors.card, in: RoundedRectangle(cornerRadius: 20))
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(WavyColors.secondaryText)
                TextField("키워드 검색", text: $likesSearch)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($searchFocused)
                    .accessibilityIdentifier("personal.likes.search")
                if !likesSearch.isEmpty {
                    Button { likesSearch = ""; searchFocused = false } label: {
                        Image(systemName: "xmark.circle.fill").frame(width: 44, height: 44)
                    }
                    .accessibilityLabel(Text("검색 지우기"))
                    .accessibilityIdentifier("personal.likes.clearSearch")
                }
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 48)
            .background(WavyColors.card, in: RoundedRectangle(cornerRadius: 14))

            if likedSnapshot.entries.isEmpty {
                ContentUnavailableView {
                    Label(likesSearch.isEmpty ? LocalizedStringKey("좋아요한 키워드가 아직 없어요.") : LocalizedStringKey("검색 결과가 없어요."), systemImage: "heart")
                } description: {
                    Text(likesAllTime ? LocalizedStringKey("랭킹에서 하트를 누르면 여기에 모입니다.") : LocalizedStringKey("다른 기간을 선택해보세요."))
                }
                .accessibilityIdentifier("personal.likes.empty")
            } else {
                LazyVStack(alignment: .leading, spacing: 12) {
                    ForEach(likedSnapshot.entries) { entry in
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "heart.fill")
                                .font(.subheadline).foregroundStyle(WavyColors.primary)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 8) {
                                Text(verbatim: entry.keyword)
                                    .font(.headline)
                                    .foregroundStyle(WavyColors.text)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .accessibilityIdentifier("personal.likes.keyword.\(entry.normalized)")
                                Text(entry.date, format: .dateTime.year().month().day())
                                    .font(.caption).foregroundStyle(WavyColors.secondaryText)
                                Text(verbatim: Locale.current.localizedString(forRegionCode: entry.countryCode) ?? entry.countryCode)
                                    .font(.caption).foregroundStyle(WavyColors.secondaryText)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(WavyColors.card, in: RoundedRectangle(cornerRadius: 18))
                    }
                }
            }
            Text("목록 끝")
                .font(.caption).foregroundStyle(WavyColors.secondaryText)
                .frame(maxWidth: .infinity, minHeight: 28)
                .accessibilityIdentifier("personal.likes.end")
        }
    }

    private func scopeButton(_ title: LocalizedStringKey, allTime: Bool) -> some View {
        Button { likesAllTime = allTime; searchFocused = false } label: {
            Text(title).font(.subheadline.weight(.semibold))
                .padding(.horizontal, 12).padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(likesAllTime == allTime ? WavyColors.primary : WavyColors.secondaryText)
                .background(likesAllTime == allTime ? WavyColors.primary.opacity(0.12) : .clear, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(likesAllTime == allTime ? .isSelected : [])
        .accessibilityIdentifier(allTime ? "personal.likes.allTime" : "personal.likes.byPeriod")
    }

    private var refreshWarning: some View {
        Text("일부 데이터를 갱신하지 못했어요. 마지막으로 불러온 내용을 표시합니다.")
            .font(.footnote).foregroundStyle(WavyColors.falling)
    }

    private func reloadPersonal() async {
        now = Date()
        if showsLikes { await store.loadPersonalLikes() } else { await store.loadHistory() }
    }

    @ViewBuilder
    private func recordsContent(_ snapshot: PersonalHistorySnapshot) -> some View {
        WavyAdaptiveStack(spacing: 16) {
            statistic("전체 입력", value: snapshot.entries.count, id: "personal.totalInputs")
            statistic("키워드 종류", value: snapshot.keywordCount, id: "personal.keywordCount")
        }
        .padding(20)
        .background(WavyColors.card, in: RoundedRectangle(cornerRadius: 20))

        if snapshot.entries.isEmpty {
            ContentUnavailableView {
                Label {
                    Text("이 기간에 남긴 기록이 없어요.")
                        .accessibilityIdentifier("personal.empty")
                } icon: {
                    Image(systemName: "calendar")
                }
            } description: {
                Text("다른 기간을 선택해보세요.")
            }
        } else {
            LazyVStack(spacing: 12) {
                ForEach(snapshot.entries) { item in
                    HStack(alignment: .top, spacing: 16) {
                        Circle().fill(WavyColors.primary.opacity(0.8)).frame(width: 7, height: 7).padding(.top, 6)
                        VStack(alignment: .leading, spacing: 8) {
                            Text(item.date, format: .dateTime.year().month().day())
                                .font(.caption).foregroundStyle(WavyColors.secondaryText)
                            Text(verbatim: item.keyword)
                                .font(.headline).foregroundStyle(WavyColors.text)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityIdentifier("personal.keyword.\(item.id)")
                        }
                        Spacer(minLength: 0)
                        if let rank = item.rank {
                            Text(verbatim: "#\(rank.formatted())")
                                .font(.headline).foregroundStyle(WavyColors.primary)
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(WavyColors.card, in: RoundedRectangle(cornerRadius: 18))
                }
            }
            Text("목록 끝")
                .font(.caption)
                .foregroundStyle(WavyColors.secondaryText)
                .frame(maxWidth: .infinity, minHeight: 28)
                .accessibilityIdentifier("personal.end")
        }
    }

    private func statistic(_ title: LocalizedStringKey, value: Int, id: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.caption).foregroundStyle(WavyColors.secondaryText)
            Text(value, format: .number)
                .font(.title2.weight(.bold).monospacedDigit())
                .foregroundStyle(WavyColors.text)
                .accessibilityIdentifier(id)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 전체 히스토리와 내 기록이 같은 기간 경계·탐색 동작을 사용하되 선택 상태는 따로 보관한다.
private struct HistoryPeriodControls: View {
    @Binding var period: TrendPeriod
    @Binding var anchor: Date
    let now: Date
    let idPrefix: String
    @State private var showsDatePicker = false

    private var window: TrendWindow { TrendWindow(period: period, anchor: anchor) }

    var body: some View {
        VStack(spacing: 24) {
            WavyAdaptiveStack(spacing: 6) {
                ForEach(TrendPeriod.allCases) { value in
                    Button { period = value } label: {
                        Text(LocalizedStringKey(value.titleKey))
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundStyle(period == value ? .white : WavyColors.secondaryText)
                            .background(period == value ? WavyColors.primaryFill : .clear, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(period == value ? .isSelected : [])
                    .accessibilityIdentifier("\(idPrefix).period.\(value.rawValue)")
                }
            }
            .padding(4)
            .background(WavyColors.card, in: RoundedRectangle(cornerRadius: 26))

            HStack(spacing: 8) {
                Button { anchor = window.shifted(by: -1).start } label: {
                    Image(systemName: "chevron.backward").frame(width: 44, height: 44)
                }
                .accessibilityLabel(Text("이전 기간"))
                .accessibilityIdentifier("\(idPrefix).previous")
                VStack(spacing: 4) {
                    Button { showsDatePicker = true } label: {
                        HStack(spacing: 4) {
                            Text(verbatim: window.title())
                                .font(.subheadline.weight(.semibold))
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                            Image(systemName: "calendar").font(.caption)
                        }
                        .foregroundStyle(WavyColors.text)
                        .frame(minHeight: 44)
                    }
                    .accessibilityLabel(Text("기간 선택"))
                    .accessibilityValue(Text(verbatim: window.title()))
                    .accessibilityIdentifier("\(idPrefix).datePicker")
                    if !window.contains(now) {
                        Button(LocalizedStringKey(period.currentTitleKey)) { anchor = now }
                            .font(.caption.weight(.semibold))
                            .frame(minHeight: 44)
                            .accessibilityIdentifier("\(idPrefix).current")
                    }
                }
                .frame(maxWidth: .infinity)
                Button { anchor = window.shifted(by: 1).start } label: {
                    Image(systemName: "chevron.forward").frame(width: 44, height: 44)
                }
                .disabled(window.shifted(by: 1).start > now)
                .accessibilityLabel(Text("다음 기간"))
                .accessibilityIdentifier("\(idPrefix).next")
            }
            .tint(WavyColors.primary)
        }
        .sheet(isPresented: $showsDatePicker) {
            ScrollView {
            VStack(spacing: 16) {
                DatePicker("기간 선택", selection: $anchor, in: ...now, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .environment(\.calendar, window.calendar)
                    .padding(.horizontal)
                Button("완료") { showsDatePicker = false }
                    .buttonStyle(.borderedProminent)
                    .tint(WavyColors.primaryFill)
                    .accessibilityIdentifier("\(idPrefix).datePicker.close")
            }
            .padding(.vertical)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
            }
            .tint(WavyColors.primary)
            .presentationDetents([.medium, .large])
        }
    }
}