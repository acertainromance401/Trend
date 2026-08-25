import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: KeywordStore

    var body: some View {
        Group {
            if store.hasSubmittedToday {
                RankingView()
            } else {
                TodayInputView()
            }
        }
        .task { await store.refreshFromCloud() }
    }
}

#Preview {
    ContentView().environmentObject(KeywordStore())
}
