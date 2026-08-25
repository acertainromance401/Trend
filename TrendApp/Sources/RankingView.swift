import SwiftUI

struct RankingView: View {
    @EnvironmentObject private var store: KeywordStore

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text("TODAY")
                        .font(.system(size: 14, weight: .semibold))
                        .kerning(3)
                        .foregroundStyle(.secondary)
                        .padding(.top, 24)

                    if let mine = store.myRankedKeyword {
                        myKeywordCard(mine)
                    }

                    Divider()

                    Text("오늘의 TREND")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.secondary)

                    VStack(spacing: 0) {
                        ForEach(store.rankedKeywords) { item in
                            rankRow(item, isMine: item.normalized == store.todaysKeywordNormalized)
                            if item.id != store.rankedKeywords.last?.id {
                                Divider()
                            }
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
            }
            .refreshable { await store.refreshFromCloud() }

            Divider()
            BannerAdView()
                .frame(height: 50)
        }
        .background(Color(.systemBackground))
    }

    @ViewBuilder
    private func myKeywordCard(_ item: RankedKeyword) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("내 키워드")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            Text(item.display)
                .font(.system(size: 24, weight: .bold))

            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text("#\(item.rank)")
                    .font(.system(size: 48, weight: .heavy))
                trendLabel(item.trend)
                    .font(.system(size: 18, weight: .semibold))
            }
        }
    }

    @ViewBuilder
    private func rankRow(_ item: RankedKeyword, isMine: Bool) -> some View {
        HStack(spacing: 12) {
            Text("\(item.rank)")
                .font(.system(size: 16, weight: .semibold))
                .frame(width: 28, alignment: .leading)

            HStack(spacing: 4) {
                if isMine {
                    Text("★")
                        .foregroundStyle(.primary)
                }
                Text(item.display)
                    .font(.system(size: 16, weight: isMine ? .bold : .regular))
            }

            Spacer()

            trendLabel(item.trend)
                .font(.system(size: 14, weight: .medium))
        }
        .padding(.vertical, 12)
    }

    @ViewBuilder
    private func trendLabel(_ trend: RankedKeyword.Trend) -> some View {
        switch trend {
        case .up(let delta):
            Text("▲\(delta)").foregroundStyle(.red)
        case .down(let delta):
            Text("▼\(delta)").foregroundStyle(.blue)
        case .same:
            Text("─").foregroundStyle(.secondary)
        case .new:
            Text("NEW").foregroundStyle(.green)
        }
    }
}

#Preview {
    RankingView().environmentObject(KeywordStore())
}
