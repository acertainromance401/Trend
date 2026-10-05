import SwiftUI
import WebKit

struct GlobeView: View {
    @EnvironmentObject private var keywordStore: KeywordStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @StateObject private var store = GlobeTrendStore()
    @State private var selectedCountry: GlobeCountry?
    @State private var showCountryPicker = false
    @State private var showCountryRanking = false
    @State private var pendingCountry: GlobeCountry?
    @State private var rendererReady = false
    @State private var rendererFailed = false
    @State private var rendererVersion = 0
    @State private var resetVersion = 0
    @State private var zoomStep = 0
    @State private var isVisible = false

    private var day: String { GlobeTrendStore.dayKey(Date()) }

    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 12) {
                ScrollView {
                    VStack(spacing: 8) {
                    HStack {
                        Text("지구").font(.title2.weight(.bold))
                        Spacer()
                        Button {
                            if rendererFailed {
                                rendererReady = false
                                rendererFailed = false
                                rendererVersion += 1
                            }
                            Task { await store.load(day: day, force: true) }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .frame(width: 44, height: 44)
                        }
                        .disabled(store.isLoading)
                        .accessibilityLabel(Text("새로고침"))
                        WavyInformationButton()
                    }
                    .padding(.horizontal, 24)

                    WavyAdaptiveStack(spacing: 24) {
                        statistic("오늘 총 입력", value: store.hasLoaded ? store.totalCount : nil)
                        Button { showCountryRanking = true } label: {
                            HStack(spacing: 10) {
                                statistic("참여 국가", value: store.hasLoaded ? store.countries.count : nil)
                                Image(systemName: "chart.bar.xaxis")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(WavyColors.primary)
                            }
                            .padding(10)
                            .frame(minHeight: 44)
                            .background(WavyColors.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                            .overlay {
                                RoundedRectangle(cornerRadius: 8)
                                    .strokeBorder(WavyColors.primary.opacity(0.22), lineWidth: 1)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text("국가별 입력 순위"))
                        .accessibilityValue(store.hasLoaded ? store.countries.count.formatted() : "-")
                        Text(Date(), format: .dateTime.month().day())
                            .font(.caption)
                            .foregroundStyle(WavyColors.secondaryText)
                    }
                    .padding(.horizontal, 24)
                    }
                }
                .frame(height: min(geometry.size.height * 0.3, dynamicTypeSize.isAccessibilitySize ? 230 : 132))

                    ZStack(alignment: .topTrailing) {
                        GlobeWebView(
                            countries: store.countries,
                            selectedCode: selectedCountry?.code,
                            homeCode: keywordStore.countryCode,
                            dark: colorScheme == .dark,
                            reduceMotion: reduceMotion,
                            active: isVisible && scenePhase == .active && !rendererFailed,
                            resetVersion: resetVersion,
                            zoomStep: zoomStep,
                            onCountry: { selectedCountry = GlobeCountry(code: $0) },
                            onReady: { rendererReady = true },
                            onFailure: { rendererFailed = true }
                        )
                        .id(rendererVersion)
                        .accessibilityLabel(Text("지구"))

                        if !rendererReady && !rendererFailed {
                            ProgressView()
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                        if rendererFailed {
                            ContentUnavailableView {
                                Label("지구를 표시하지 못했어요.", systemImage: "globe")
                            } actions: {
                                Button("다시 시도") {
                                    rendererReady = false
                                    rendererFailed = false
                                    rendererVersion += 1
                                }
                            }
                        } else {
                            VStack(spacing: 8) {
                                globeControl("plus.magnifyingglass", label: "확대") { zoomStep += 1 }
                                globeControl("minus.magnifyingglass", label: "축소") { zoomStep -= 1 }
                                globeControl("arrow.counterclockwise", label: "지구 초기 위치") { resetVersion += 1 }
                            }
                            .padding(16)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(WavyColors.card)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay {
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(WavyColors.primary.opacity(0.2), lineWidth: 1)
                            .allowsHitTesting(false)
                    }
                    .padding(.horizontal, 16)

                ScrollView {
                    VStack(spacing: 12) {
                    WavyAdaptiveStack(spacing: 8) {
                    HStack(spacing: 8) {
                        Text("입력 적음")
                        Rectangle()
                            .fill(LinearGradient(colors: [
                                Color(red: 238.0 / 255, green: 242.0 / 255, blue: 255.0 / 255),
                                WavyColors.primaryFill,
                                Color(red: 38.0 / 255, green: 43.0 / 255, blue: 126.0 / 255)
                            ], startPoint: .leading, endPoint: .trailing))
                            .frame(maxWidth: 130, minHeight: 6, maxHeight: 6)
                            .accessibilityHidden(true)
                        Text("입력 많음")
                    }
                        Text(store.hasLoaded ? store.maximumCount.formatted() : "-")
                            .monospacedDigit()
                    }
                    .font(.caption)
                    .foregroundStyle(WavyColors.secondaryText)
                    .padding(.horizontal, 24)

                    if store.isLoading {
                        ProgressView("불러오는 중")
                    } else if store.loadFailed {
                        VStack(spacing: 6) {
                            Text(store.hasLoaded ? LocalizedStringKey("일부 데이터를 갱신하지 못했어요. 마지막으로 불러온 내용을 표시합니다.") : LocalizedStringKey("국가별 데이터를 불러오지 못했어요."))
                                .font(.footnote)
                                .foregroundStyle(WavyColors.falling)
                            Button("다시 시도") { Task { await store.load(day: day, force: true) } }
                        }
                        .padding(.horizontal, 24)
                    }

                    Button { showCountryPicker = true } label: {
                        Label("국가 선택", systemImage: "list.bullet")
                            .font(.subheadline.weight(.semibold))
                            .frame(minHeight: 44)
                    }
                    Text("기기 지역 설정을 기준으로 집계합니다.")
                        .font(.caption)
                        .foregroundStyle(WavyColors.secondaryText)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                    }
                    .frame(maxWidth: .infinity)
                }
                .frame(height: min(geometry.size.height * 0.25, dynamicTypeSize.isAccessibilitySize ? 210 : 140))
            }
            .padding(.vertical, 12)
        }
        .background(WavyColors.background)
        .tint(WavyColors.primary)
        .task(id: day) { await store.load(day: day) }
        .onAppear { isVisible = true }
        .onDisappear { isVisible = false }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await store.load(day: day) } }
        }
        .sensoryFeedback(.selection, trigger: selectedCountry?.code) { _, code in code != nil }
        .sheet(item: $selectedCountry) { country in
            countrySummary(country)
                .presentationDetents([.height(360), .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showCountryRanking, onDismiss: {
            if let country = pendingCountry {
                pendingCountry = nil
                selectedCountry = country
            }
        }) {
            countryRanking
                .presentationDetents([.height(360), .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showCountryPicker, onDismiss: {
            selectedCountry = pendingCountry
            pendingCountry = nil
        }) {
            GlobeCountryPicker(countries: store.countries, hasLoaded: store.hasLoaded) { country in
                pendingCountry = country
                showCountryPicker = false
            }
        }
    }

    private func statistic(_ title: LocalizedStringKey, value: Int?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(WavyColors.secondaryText)
            Text(value?.formatted() ?? "-")
                .font(.title3.weight(.bold).monospacedDigit())
                .foregroundStyle(WavyColors.text)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func globeControl(_ icon: String, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .frame(width: 44, height: 44)
                .background(.regularMaterial, in: Circle())
        }
        .accessibilityLabel(Text(label))
        .disabled(!rendererReady)
    }

    private var countryRanking: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if store.hasLoaded {
                        WavyAdaptiveStack(spacing: 24) {
                            statistic("오늘 총 입력", value: store.totalCount)
                            statistic("참여 국가", value: store.countries.count)
                        }
                        if store.countries.isEmpty {
                            ContentUnavailableView {
                                Label("참여 국가가 아직 없어요.", systemImage: "globe")
                            }
                        } else {
                            LazyVStack(spacing: 0) {
                                ForEach(store.countries) { summary in
                                    let country = GlobeCountry(code: summary.countryCode)
                                    let rank = 1 + store.countries.filter { $0.totalCount > summary.totalCount }.count
                                    Button {
                                        pendingCountry = country
                                        showCountryRanking = false
                                    } label: {
                                        HStack(alignment: .top, spacing: 12) {
                                            Text(rank, format: .number)
                                                .font(.headline.monospacedDigit())
                                                .foregroundStyle(WavyColors.primary)
                                                .frame(minWidth: 30, alignment: .leading)
                                            VStack(alignment: .leading, spacing: 8) {
                                                WavyAdaptiveStack(spacing: 8) {
                                                    Text(verbatim: country.name)
                                                        .font(.body.weight(.semibold))
                                                        .foregroundStyle(WavyColors.text)
                                                        .frame(maxWidth: .infinity, alignment: .leading)
                                                    Text(summary.totalCount, format: .number)
                                                        .font(.headline.monospacedDigit())
                                                        .foregroundStyle(WavyColors.primary)
                                                        .accessibilityLabel(Text(verbatim: String(format: NSLocalizedString("input_count_format", comment: "입력 횟수"), summary.totalCount.formatted())))
                                                }
                                                ProgressView(value: Double(summary.totalCount), total: Double(max(store.maximumCount, 1)))
                                                    .tint(WavyColors.primaryFill)
                                                    .accessibilityHidden(true)
                                            }
                                            Image(systemName: "chevron.right")
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(WavyColors.secondaryText)
                                                .padding(.top, 5)
                                        }
                                        .padding(.vertical, 14)
                                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    Divider()
                                }
                            }
                        }
                        if store.loadFailed {
                            Text("일부 데이터를 갱신하지 못했어요. 마지막으로 불러온 내용을 표시합니다.")
                                .font(.footnote)
                                .foregroundStyle(WavyColors.falling)
                        }
                    } else if store.loadFailed {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("국가별 데이터를 불러오지 못했어요.")
                                .foregroundStyle(WavyColors.falling)
                            Button("다시 시도") { Task { await store.load(day: day, force: true) } }
                        }
                    } else {
                        ProgressView("불러오는 중")
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(24)
            }
            .background(WavyColors.background)
            .navigationTitle("국가별 입력 순위")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("닫기") { showCountryRanking = false }
                }
            }
        }
        .tint(WavyColors.primary)
    }

    private func countrySummary(_ country: GlobeCountry) -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if store.hasLoaded {
                        let summary = store.summary(for: country.code)
                        WavyAdaptiveStack(spacing: 24) {
                            statistic("오늘 입력", value: summary?.totalCount ?? 0)
                            statistic("키워드", value: summary?.keywordCount ?? 0)
                        }
                        if let summary, !summary.keywords.isEmpty {
                            Text("상위 키워드").font(.subheadline.weight(.semibold))
                            ForEach(summary.keywords, id: \.normalizedKeyword) { keyword in
                                WavyAdaptiveStack {
                                    Text(verbatim: keyword.display)
                                        .font(.body.weight(.medium))
                                        .fixedSize(horizontal: false, vertical: true)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    Text(keyword.count, format: .number)
                                        .font(.subheadline.monospacedDigit())
                                        .foregroundStyle(WavyColors.primary)
                                        .accessibilityLabel(Text(verbatim: String(format: NSLocalizedString("input_count_format", comment: "입력 횟수"), keyword.count.formatted())))
                                }
                            }
                        } else {
                            Text("이 나라의 오늘 입력이 아직 없어요.")
                                .foregroundStyle(WavyColors.secondaryText)
                        }
                        if store.loadFailed {
                            Text("일부 데이터를 갱신하지 못했어요. 마지막으로 불러온 내용을 표시합니다.")
                                .font(.footnote)
                                .foregroundStyle(WavyColors.falling)
                        }
                    } else if store.loadFailed {
                        Text("국가별 데이터를 불러오지 못했어요.")
                            .foregroundStyle(WavyColors.falling)
                    } else {
                        ProgressView("불러오는 중")
                    }
                }
                .padding(24)
            }
            .background(WavyColors.background)
            .navigationTitle(country.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("닫기") { selectedCountry = nil }
                }
            }
        }
        .tint(WavyColors.primary)
    }
}

private struct GlobeCountryPicker: View {
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    let countries: [CountryTrendSummary]
    let hasLoaded: Bool
    let onSelect: (GlobeCountry) -> Void

    private var visibleCountries: [GlobeCountry] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return GlobeCountry.all.filter {
            query.isEmpty || $0.name.localizedStandardContains(query) || $0.code.localizedStandardContains(query)
        }
    }

    var body: some View {
        NavigationStack {
            List(visibleCountries) { country in
                Button { onSelect(country) } label: {
                    HStack {
                        Text(verbatim: country.name)
                            .foregroundStyle(WavyColors.text)
                        Spacer()
                        Text(hasLoaded ? (countries.first { $0.countryCode == country.code }?.totalCount ?? 0).formatted() : "-")
                            .monospacedDigit()
                            .foregroundStyle(WavyColors.secondaryText)
                    }
                }
            }
            .searchable(text: $search, prompt: Text("국가 검색"))
            .navigationTitle("국가 선택")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("닫기") { dismiss() }
                }
            }
        }
    }
}

private struct GlobeWebView: UIViewRepresentable {
    let countries: [CountryTrendSummary]
    let selectedCode: String?
    let homeCode: String
    let dark: Bool
    let reduceMotion: Bool
    let active: Bool
    let resetVersion: Int
    let zoomStep: Int
    let onCountry: (String) -> Void
    let onReady: () -> Void
    let onFailure: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.userContentController.add(context.coordinator, name: "globe")
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.isOpaque = false
        view.backgroundColor = .clear
        view.scrollView.backgroundColor = .clear
        view.scrollView.isScrollEnabled = false
        view.scrollView.bounces = false
        view.navigationDelegate = context.coordinator
        context.coordinator.webView = view
        if let url = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "Globe") {
            view.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        } else {
            Task { @MainActor in onFailure() }
        }
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {
        context.coordinator.parent = self
        context.coordinator.update()
    }

    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        view.evaluateJavaScript("window.wavyGlobe?.dispose()")
        view.stopLoading()
        view.configuration.userContentController.removeScriptMessageHandler(forName: "globe")
        view.navigationDelegate = nil
    }

    @MainActor
    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        var parent: GlobeWebView
        weak var webView: WKWebView?
        private var ready = false
        private var initialized = false
        private var updating = false
        private var lastState: Data?

        init(parent: GlobeWebView) { self.parent = parent }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let body = message.body as? [String: Any], let type = body["type"] as? String else { return }
            switch type {
            case "ready":
                ready = true
                update()
            case "country":
                if let code = body["code"] as? String, code.count == 2,
                   code.utf8.allSatisfy({ (65...90).contains($0) }) {
                    parent.onCountry(code)
                }
            case "error": parent.onFailure()
            default: break
            }
        }

        func update() {
            guard ready, !updating, let webView else { return }
            let state: [String: Any] = [
                "counts": Dictionary(uniqueKeysWithValues: parent.countries.map { ($0.countryCode, $0.totalCount) }),
                "selectedCode": parent.selectedCode as Any? ?? NSNull(),
                "homeCode": parent.homeCode,
                "dark": parent.dark,
                "reduceMotion": parent.reduceMotion,
                "active": parent.active,
                "resetVersion": parent.resetVersion,
                "zoomStep": parent.zoomStep
            ]
            guard let encoded = try? JSONSerialization.data(withJSONObject: state, options: .sortedKeys), encoded != lastState else { return }
            var arguments: [String: Any] = ["state": state]
            var script = "window.wavyGlobe.update(state)"
            if !initialized {
                guard let url = Bundle.main.url(forResource: "countries", withExtension: "geojson", subdirectory: "Globe"),
                      let data = try? Data(contentsOf: url),
                      let geography = try? JSONSerialization.jsonObject(with: data) else {
                    parent.onFailure()
                    return
                }
                arguments["geography"] = geography
                script = "window.wavyGlobe.initialize(geography); window.wavyGlobe.update(state)"
            }
            updating = true
            webView.callAsyncJavaScript(script, arguments: arguments, in: nil, in: .page) { [weak self] result in
                guard let self else { return }
                self.updating = false
                switch result {
                case .success:
                    let first = !self.initialized
                    self.initialized = true
                    self.lastState = encoded
                    if first { self.parent.onReady() }
                    self.update()
                case .failure:
                    self.ready = false
                    self.parent.onFailure()
                }
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { parent.onFailure() }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { parent.onFailure() }
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { parent.onFailure() }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            decisionHandler(navigationAction.request.url?.isFileURL == true ? .allow : .cancel)
        }
    }
}