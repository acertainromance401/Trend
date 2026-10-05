import SwiftUI

struct TodayInputView: View {
    @EnvironmentObject private var store: KeywordStore
    @State private var input = KeywordStore.isInputScreenshotMode ? Self.screenshotKeyword : ""
    @State private var errorMessage: String?
    @State private var isSubmitting = false
    @FocusState private var isFocused: Bool

    private static var screenshotKeyword: String {
        switch KeywordStore.screenshotLocale {
        case "en": "AI Agents"
        case "ja": "生成AI"
        default: "AI 에이전트"
        }
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
        VStack(spacing: 32) {
            Spacer()

            VStack(spacing: 8) {
                HStack {
                    Color.clear.frame(width: 44, height: 44).accessibilityHidden(true)
                    Spacer(minLength: 0)
                    Text(verbatim: "WAVY")
                        .font(.headline)
                        .kerning(4)
                        .foregroundStyle(WavyColors.primary)
                    Spacer(minLength: 0)
                    WavyInformationButton()
                }
                .padding(.horizontal, 24)

                Text("See what's moving.")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(WavyColors.secondaryText)

                Text("오늘 가장 관심 있는 것은?")
                    .font(.title.weight(.bold))
                    .foregroundStyle(WavyColors.text)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 24)
                    .padding(.top, 8)
            }

            VStack(spacing: 12) {
                TextField("키워드를 입력하세요", text: $input)
                    .accessibilityIdentifier("today.input")
                    .textFieldStyle(.plain)
                    .font(.body)
                    .foregroundStyle(WavyColors.text)
                    .padding(.vertical, 14)
                    .padding(.horizontal, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(WavyColors.card)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(WavyColors.secondaryText.opacity(0.25), lineWidth: 1)
                    )
                    .focused($isFocused)
                    .submitLabel(.done)
                    .onSubmit(submit)

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(WavyColors.falling)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if store.iCloudUnavailable {
                    Label("iCloud 로그인이 필요합니다. 설정 앱에서 iCloud에 로그인해주세요.", systemImage: "icloud.slash")
                        .font(.footnote)
                        .foregroundStyle(WavyColors.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button(action: submit) {
                    if isSubmitting {
                        ProgressView()
                            .tint(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(WavyColors.primaryFill)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    } else {
                        Text("검색")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(WavyColors.primaryFill)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSubmitting || KeywordStore.isScreenshotMode)
                .accessibilityIdentifier("today.submit")
                .opacity(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.4 : 1)

                Text("하루 한번만 입력 가능하며 수정은 불가능 합니다")
                    .font(.footnote)
                    .foregroundStyle(WavyColors.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 32)

            Spacer()
            Spacer()
        }
        .padding(.vertical, 16)
        .frame(maxWidth: 600)
        .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(WavyColors.background)
    }

    @MainActor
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
                errorMessage = NSLocalizedString("오늘은 이미 제출했습니다.", comment: "이미 제출됨 오류")
            case .rejected(let reason):
                errorMessage = reason
            case .empty:
                errorMessage = NSLocalizedString("키워드를 입력해주세요.", comment: "빈 입력 오류")
            case .networkError:
                errorMessage = NSLocalizedString("네트워크 오류로 제출하지 못했습니다. 다시 시도해주세요.", comment: "네트워크 오류")
            case .iCloudRequired:
                errorMessage = NSLocalizedString("iCloud 로그인이 필요합니다. 설정 앱에서 iCloud에 로그인해주세요.", comment: "iCloud 로그인 필요 오류")
            }
        }
    }
}

#Preview {
    TodayInputView().environmentObject(KeywordStore())
}
