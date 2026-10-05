import SwiftUI

private enum RankingMode {
    case submissions
    case likes
}

struct RankingView: View {
    @EnvironmentObject private var store: KeywordStore
    @Environment(\.canLoadAds) private var canLoadAds
    @Environment(\.adConsentRevision) private var adConsentRevision
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .largeTitle) private var rankFontSize: CGFloat = 48
    @ScaledMetric(relativeTo: .headline) private var rankColumnWidth: CGFloat = 36
    @Namespace private var rankingRowNamespace
    @State private var rankingMode: RankingMode = .submissions

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    HStack {
                        Text(verbatim: "WAVY")
                            .font(.caption.weight(.semibold))
                            .kerning(3)
                            .foregroundStyle(WavyColors.primary)
                        Spacer()
                        WavyInformationButton()
                    }
                    .padding(.top, 12)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("랭킹")
                            .font(.caption)
                            .foregroundStyle(WavyColors.secondaryText)
                        Label {
                            Text(verbatim: "\(Locale.current.localizedString(forRegionCode: store.countryCode) ?? store.countryCode) (\(store.countryCode))")
                                .fixedSize(horizontal: false, vertical: true)
                        } icon: {
                            Image(systemName: "globe")
                        }
                        .font(.headline)
                        .foregroundStyle(WavyColors.primary)
                        .accessibilityIdentifier("ranking.country")
                    }

                    if KeywordStore.isScreenshotMode {
                        Text("미리보기 데이터").font(.caption).foregroundStyle(WavyColors.primary)
                    }

                    if let mine = store.myRankedKeyword {
                        myKeywordCard(mine)
                    }

                    if store.hasLoadedRanking && !store.rankedKeywords.isEmpty {
                        rankingSummary
                    }

                    Divider()

                    rankingModeSelector()

                    VStack(alignment: .leading, spacing: 6) {
                        Text(rankingMode == .submissions ? LocalizedStringKey("TODAY'S WAVE") : LocalizedStringKey("LIKE WAVE"))
                            .font(.subheadline.weight(.semibold))
                        Text("과거 입력 수는 오늘 순위에 포함되지 않습니다.")
                            .font(.caption)
                    }
                    .foregroundStyle(WavyColors.secondaryText)

                    if let error = store.likeError {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(WavyColors.falling)
                    }

                    if rankingMode == .likes && store.likeLoadFailed && store.hasLoadedLikes {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("좋아요를 불러오지 못했어요.", systemImage: "exclamationmark.arrow.triangle.2.circlepath")
                            Text("아래로 당겨 다시 시도해주세요.")
                        }
                        .font(.footnote)
                        .foregroundStyle(WavyColors.falling)
                    }

                    if !store.hasLoadedRanking {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 32)
                    } else if store.rankingLoadFailed && store.rankedKeywords.isEmpty {
                        ContentUnavailableView {
                            Label("랭킹을 불러오지 못했어요.", systemImage: "exclamationmark.arrow.triangle.2.circlepath")
                        } description: {
                            Text("아래로 당겨 다시 시도해주세요.")
                        }
                        .padding(.vertical, 24)
                    } else if rankingMode == .likes && store.likeLoadFailed && !store.hasLoadedLikes {
                        ContentUnavailableView {
                            Label("좋아요를 불러오지 못했어요.", systemImage: "heart.slash")
                        } description: {
                            Text("아래로 당겨 다시 시도해주세요.")
                        }
                    } else if rankingMode == .likes && !store.hasLoadedLikes {
                        ProgressView().frame(maxWidth: .infinity).padding(.vertical, 32)
                    } else if store.rankedKeywords.isEmpty {
                        ContentUnavailableView {
                            Label("아직 오늘의 파도가 없어요.", systemImage: "water.waves")
                        } description: {
                            Text("오늘의 제출이 집계에 반영되기를 기다리고 있어요.")
                        }
                    } else {
                        let visibleItems = rankingMode == .submissions ? store.rankedKeywords : store.rankedKeywordsByLikes
                        LazyVStack(spacing: 0) {
                            ForEach(visibleItems) { item in
                                VStack(spacing: 0) {
                                    rankRow(item, isMine: item.normalized == store.todaysKeywordNormalized)
                                    Divider()
                                        .opacity(item.id == visibleItems.last?.id ? 0 : 1)
                                }
                                .background(WavyColors.background)
                                .matchedGeometryEffect(id: item.id, in: rankingRowNamespace, properties: .position)
                                .transition(reduceMotion ? .identity : .opacity)
                            }
                        }
                        .animation(
                            reduceMotion || rankingMode != .likes ? nil : .spring(response: 0.55, dampingFraction: 0.82),
                            value: visibleItems.map(\.id)
                        )
                    }

                    DisclosureGroup("랭킹 집계 기준") {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("같은 키워드는 오늘 입력 횟수를 합쳐 한 줄로 표시합니다. 과거 입력은 히스토리에만 포함됩니다.")
                            Text("순위 변화는 어제와 비교합니다. 어제 순위가 없으면 오늘 진입으로 표시됩니다.")
                        }
                        .font(.footnote)
                        .foregroundStyle(WavyColors.secondaryText)
                        .padding(.vertical, 8)
                    }
                    if !KeywordStore.isScreenshotMode && canLoadAds {
                        Divider()
                        AdaptiveBannerView()
                            .id(adConsentRevision)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            .refreshable { await store.refreshFromCloud() }

        }
        .background(WavyColors.background)
    }

    private var rankingSummary: some View {
        WavyAdaptiveStack(spacing: 20) {
            summaryValue("오늘 총 입력", value: store.rankedKeywords.reduce(0) { $0 + $1.count }, id: "ranking.totalInputs")
            summaryValue("오늘 키워드", value: store.rankedKeywords.count, id: "ranking.keywordCount")
        }
        .padding(18)
        .background(WavyColors.card, in: RoundedRectangle(cornerRadius: 18))
    }

    private func summaryValue(_ title: LocalizedStringKey, value: Int, id: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.caption).foregroundStyle(WavyColors.secondaryText)
            Text(value, format: .number)
                .font(.title3.weight(.bold).monospacedDigit())
                .foregroundStyle(WavyColors.text)
                .accessibilityIdentifier(id)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func rankingModeSelector() -> some View {
        WavyAdaptiveStack(spacing: 8) {
            Button {
                rankingMode = .submissions
            } label: {
                Text("입력량")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 24)
                    .padding(.vertical, 10)
                    .foregroundStyle(rankingMode == .submissions ? .white : WavyColors.text)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(rankingMode == .submissions ? WavyColors.primaryFill : WavyColors.card)
                    )
            }
            .accessibilityIdentifier("ranking.mode.submissions")

            Button {
                rankingMode = .likes
            } label: {
                Text("좋아요")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 24)
                    .padding(.vertical, 10)
                    .foregroundStyle(rankingMode == .likes ? .white : WavyColors.text)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(rankingMode == .likes ? WavyColors.primaryFill : WavyColors.card)
                    )
            }
            .accessibilityIdentifier("ranking.mode.likes")
        }
    }

    @ViewBuilder
    private func myKeywordCard(_ item: RankedKeyword) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("YOUR WAVE")
                .font(.caption.weight(.semibold))
                .kerning(1)
                .foregroundStyle(WavyColors.secondaryText)
            Text(verbatim: item.display)
                .font(.title2.weight(.bold))
                .foregroundStyle(WavyColors.text)
                .fixedSize(horizontal: false, vertical: true)

            WavyAdaptiveStack(spacing: 12) {
                Text(verbatim: "#\(item.rank.formatted())")
                    .font(.system(size: rankFontSize, weight: .heavy))
                    .foregroundStyle(WavyColors.text)
                    .contentTransition(.numericText(value: Double(item.rank)))
                    .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.75), value: item.rank)
                if store.hasLoadedPreviousRanking {
                    trendLabel(item.trend)
                        .font(.headline)
                }
            }

            Text(verbatim: String(
                format: NSLocalizedString("today_input_count_format", comment: "오늘 해당 키워드 입력 횟수"),
                item.count.formatted()
            ))
                .font(.headline.monospacedDigit())
                .foregroundStyle(WavyColors.primary)
                .accessibilityIdentifier("ranking.myInputs")
                .contentTransition(.numericText(value: Double(item.count)))
                .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.75), value: item.count)
        }
    }

    @ViewBuilder
    private func rankRow(_ item: RankedKeyword, isMine: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(item.rank, format: .number)
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(WavyColors.text)
                    .frame(minWidth: rankColumnWidth, alignment: .leading)
                    .contentTransition(.numericText(value: Double(item.rank)))
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: item.rank)
                WavyAdaptiveStack(spacing: 8) {
                    Text(verbatim: (isMine ? "★ " : "") + item.display)
                        .font(isMine ? .headline : .body)
                        .foregroundStyle(WavyColors.text)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if rankingMode == .submissions && store.hasLoadedPreviousRanking {
                        trendLabel(item.trend)
                            .font(.caption.weight(.semibold))
                    }
                }
            }
            ViewThatFits(in: .horizontal) {
                if !dynamicTypeSize.isAccessibilitySize {
                    HStack(spacing: 12) {
                        inputCount(item)
                            .fixedSize(horizontal: true, vertical: true)
                        Spacer(minLength: 0)
                        RankingLikeButton(normalized: item.normalized, display: item.display)
                            .fixedSize()
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    inputCount(item)
                        .fixedSize(horizontal: false, vertical: true)
                    RankingLikeButton(normalized: item.normalized, display: item.display)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.leading, dynamicTypeSize.isAccessibilitySize ? 0 : rankColumnWidth + 12)
        }
        .padding(.vertical, 12)
    }

    private func inputCount(_ item: RankedKeyword) -> some View {
        Text(verbatim: String(
            format: NSLocalizedString("today_input_count_format", comment: "오늘 입력 횟수"), item.count.formatted()
        ))
        .font(.subheadline.weight(.semibold).monospacedDigit())
        .foregroundStyle(WavyColors.primary)
        .accessibilityIdentifier("ranking.inputs.\(item.normalized)")
    }

    @ViewBuilder
    private func trendLabel(_ trend: RankedKeyword.Trend) -> some View {
        switch trend {
        case .up(let delta):
            Text("▲\(delta)").foregroundStyle(WavyColors.rising)
        case .down(let delta):
            Text("▼\(delta)").foregroundStyle(WavyColors.falling)
        case .same:
            Text("─").foregroundStyle(WavyColors.secondaryText)
        case .new:
            HStack(spacing: 2) {
                ZStack {
                    WaveRipple()
                    Circle()
                        .fill(WavyColors.primary)
                        .frame(width: 5, height: 5)
                }
                .frame(width: 14, height: 14)
                Text("오늘 진입")
                    .fixedSize(horizontal: false, vertical: true)
                    .foregroundStyle(WavyColors.primary)
            }
        }
    }
}

private struct RankingLikeButton: View {
    @EnvironmentObject private var store: KeywordStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var requestedLikedState: Bool?
    @State private var pressFeedback = 0
    @State private var likedFeedback = 0
    @State private var unlikedFeedback = 0
    @State private var errorFeedback = 0

    let normalized: String
    let display: String

    private var isLiked: Bool { store.likedKeywords.contains(normalized) }
    private var isPending: Bool { store.pendingLikeKeywords.contains(normalized) }
    private var count: Int { store.likeCount(for: normalized) }

    var body: some View {
        Button {
            requestedLikedState = !isLiked
            pressFeedback += 1
            store.toggleLike(for: normalized, display: display)
            if !isPending { finishRequest() }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: isLiked ? "heart.fill" : "heart")
                    .font(.system(size: 21, weight: .semibold))
                    .symbolEffect(.bounce, value: reduceMotion ? 0 : likedFeedback)
                    .opacity(isPending ? 0.2 : 1)
                    .frame(width: 26, height: 26)
                    .overlay {
                        if isPending {
                            ProgressView()
                                .controlSize(.small)
                                .tint(isLiked ? .white : WavyColors.primary)
                        }
                    }
                Group {
                    if store.hasLoadedLikes {
                        Text(count, format: .number)
                            .contentTransition(.numericText(value: Double(count)))
                    } else {
                        Text(verbatim: "-")
                    }
                }
                .font(.subheadline.weight(.bold).monospacedDigit())
                .frame(minWidth: 24)
            }
            .padding(.horizontal, 14)
            .frame(minWidth: 88, minHeight: 48)
            .foregroundStyle(isLiked ? .white : WavyColors.secondaryText)
            .background(isLiked ? WavyColors.primaryFill : WavyColors.card, in: Capsule())
            .overlay {
                Capsule().strokeBorder(isLiked ? WavyColors.primaryFill : WavyColors.primary.opacity(0.25), lineWidth: 1)
            }
            .contentShape(Capsule())
        }
        .buttonStyle(RankingLikeButtonStyle())
        .disabled(!store.hasSubmittedToday || !store.hasLoadedLikes || store.isLoading || store.iCloudUnavailable || isPending)
        .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.65), value: isLiked)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: count)
        .sensoryFeedback(.impact(weight: .light, intensity: 0.7), trigger: pressFeedback)
        .sensoryFeedback(.success, trigger: likedFeedback)
        .sensoryFeedback(.selection, trigger: unlikedFeedback)
        .sensoryFeedback(.error, trigger: errorFeedback)
        .onChange(of: isPending) { previous, pending in
            if previous && !pending { finishRequest() }
        }
        .accessibilityLabel(Text(verbatim: String(
            format: NSLocalizedString(isLiked ? "unlike_keyword_format" : "like_keyword_format", comment: "좋아요 버튼"),
            display
        )))
        .accessibilityValue(store.hasLoadedLikes ? count.formatted() : "-")
        .accessibilityAddTraits(isLiked ? .isSelected : [])
        .accessibilityIdentifier("ranking.like.\(normalized)")
    }

    private func finishRequest() {
        guard let requestedLikedState else { return }
        self.requestedLikedState = nil
        guard store.hasSubmittedToday, store.hasLoadedLikes else { return }
        if isLiked == requestedLikedState {
            if isLiked {
                likedFeedback += 1
            } else {
                unlikedFeedback += 1
            }
        } else if store.likeError != nil {
            errorFeedback += 1
        }
    }
}

private struct RankingLikeButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.9 : 1)
            .animation(reduceMotion ? nil : .spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

#Preview {
    RankingView().environmentObject(KeywordStore())
}
