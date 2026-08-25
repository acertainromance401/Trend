import SwiftUI

struct TodayInputView: View {
    @EnvironmentObject private var store: KeywordStore
    @State private var input: String = ""
    @State private var errorMessage: String?
    @State private var isSubmitting = false
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            VStack(spacing: 8) {
                Text("TREND")
                    .font(.system(size: 16, weight: .semibold))
                    .kerning(4)
                    .foregroundStyle(.secondary)

                Text("오늘 가장 관심 있는 것은?")
                    .font(.system(size: 26, weight: .bold))
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 12) {
                TextField("키워드를 입력하세요", text: $input)
                    .textFieldStyle(.plain)
                    .font(.system(size: 18))
                    .padding(.vertical, 14)
                    .padding(.horizontal, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(Color.primary.opacity(0.15), lineWidth: 1)
                    )
                    .focused($isFocused)
                    .submitLabel(.search)
                    .onSubmit(submit)

                if let errorMessage {
                    Text(errorMessage)
                        .font(.system(size: 13))
                        .foregroundStyle(.red)
                }

                Button(action: submit) {
                    if isSubmitting {
                        ProgressView()
                            .tint(Color(.systemBackground))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.primary)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    } else {
                        Text("검색")
                            .font(.system(size: 17, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.primary)
                            .foregroundStyle(Color(.systemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                .disabled(input.trimmingCharacters(in: .whitespaces).isEmpty || isSubmitting)
                .opacity(input.trimmingCharacters(in: .whitespaces).isEmpty ? 0.4 : 1)
            }
            .padding(.horizontal, 32)

            Spacer()
            Spacer()
        }
        .background(Color(.systemBackground))
    }

    private func submit() {
        isFocused = false
        guard !isSubmitting else { return }
        isSubmitting = true
        Task {
            let result = await store.submit(rawKeyword: input)
            isSubmitting = false
            switch result {
            case .success:
                errorMessage = nil
            case .alreadySubmittedToday:
                errorMessage = "오늘은 이미 제출했습니다."
            case .rejected(let reason):
                errorMessage = reason
            case .empty:
                errorMessage = "키워드를 입력해주세요."
            case .networkError:
                errorMessage = "네트워크 오류로 제출하지 못했습니다. 다시 시도해주세요."
            case .iCloudRequired:
                errorMessage = "iCloud 로그인이 필요합니다. 설정 앱에서 iCloud에 로그인해주세요."
            }
        }
    }
}

#Preview {
    TodayInputView().environmentObject(KeywordStore())
}
