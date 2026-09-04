import SwiftUI

struct RankingView: View {
    @EnvironmentObject private var store: KeywordStore
    @Environment(\.canLoadAds) private var canLoadAds

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text("WAVY")
                        .font(.system(size: 14, weight: .semibold))
                        .kerning(3)
                        .foregroundStyle(WavyColors.primary)
                        .padding(.top, 24)

                    if let mine = store.myRankedKeyword {
                        myKeywordCard(mine)
                    }

                    Divider()

                    Text("TODAY'S WAVE")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(WavyColors.secondaryText)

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
                    } else if store.rankedKeywords.isEmpty {
                        ContentUnavailableView {
                            Label("아직 오늘의 파도가 없어요.", systemImage: "waveform.path.ecg")
                        } description: {
                            Text("첫 번째 키워드를 남겨보세요.")
                        }
                        .padding(.vertical, 24)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(store.rankedKeywords) { item in
                                rankRow(item, isMine: item.normalized == store.todaysKeywordNormalized)
                                if item.id != store.rankedKeywords.last?.id {
                                    Divider()
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
            }
            .refreshable { await store.refreshFromCloud() }

            if !KeywordStore.isScreenshotMode && canLoadAds {
                Divider()
                BannerAdView()
                    .frame(height: 50)
            }
        }
        .background(WavyColors.background)
    }

    @ViewBuilder
    private func myKeywordCard(_ item: RankedKeyword) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("YOUR WAVE")
                .font(.system(size: 13, weight: .semibold))
                .kerning(1)
                .foregroundStyle(WavyColors.secondaryText)
            Text(item.display)
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(WavyColors.text)

            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text("#\(item.rank)")
                    .font(.system(size: 48, weight: .heavy))
                    .foregroundStyle(WavyColors.text)
                    .contentTransition(.numericText(value: Double(item.rank)))
                    .animation(.spring(response: 0.45, dampingFraction: 0.75), value: item.rank)
                trendLabel(item.trend)
                    .font(.system(size: 18, weight: .semibold))
            }

            Text(verbatim: String(
                format: NSLocalizedString("count_submitted_format", value: "%d회 제출됨", comment: "누적 제출 횟수 (YOUR WAVE 카드)"),
                item.count
            ))
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(WavyColors.secondaryText)
                .contentTransition(.numericText(value: Double(item.count)))
                .animation(.spring(response: 0.45, dampingFraction: 0.75), value: item.count)
        }
    }

    @ViewBuilder
    private func rankRow(_ item: RankedKeyword, isMine: Bool) -> some View {
        HStack(spacing: 12) {
            Text("\(item.rank)")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(WavyColors.text)
                .frame(width: 28, alignment: .leading)
                .contentTransition(.numericText(value: Double(item.rank)))
                .animation(.spring(response: 0.45, dampingFraction: 0.75), value: item.rank)

            HStack(spacing: 4) {
                if isMine {
                    Text("★")
                        .foregroundStyle(WavyColors.primary)
                }
                Text(item.display)
                    .font(.system(size: 16, weight: isMine ? .bold : .regular))
                    .foregroundStyle(WavyColors.text)
            }

            Spacer()

            Text(verbatim: String(
                format: NSLocalizedString("count_short_format", value: "%d회", comment: "누적 제출 횟수 (리스트 항목)"),
                item.count
            ))
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(WavyColors.secondaryText)
                .contentTransition(.numericText(value: Double(item.count)))
                .animation(.spring(response: 0.45, dampingFraction: 0.75), value: item.count)

            trendLabel(item.trend)
                .font(.system(size: 14, weight: .medium))
                .lineLimit(1)
                .fixedSize()
                .frame(minWidth: 44, alignment: .trailing)
        }
        .padding(.vertical, 12)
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
                Text("NEW")
                    .fixedSize()
                    .foregroundStyle(WavyColors.primary)
            }
        }
    }
}

#Preview {
    RankingView().environmentObject(KeywordStore())
}
