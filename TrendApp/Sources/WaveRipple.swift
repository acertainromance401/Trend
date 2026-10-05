import SwiftUI

/// 새로운 인기 키워드가 등장했을 때 중앙에서 바깥으로 퍼지는 파동 효과.
/// WAVY 브랜드 컨셉("사람 → 키워드 → 데이터 → 파동")을 시각적으로 표현한다.
struct WaveRipple: View {
    var color: Color = WavyColors.primary
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isAnimating = false

    var body: some View {
        ZStack {
            ripple(delay: 0)
            ripple(delay: 0.2)
        }
        .onAppear { isAnimating = !reduceMotion }
        .onChange(of: reduceMotion) { _, value in isAnimating = !value }
    }

    private func ripple(delay: Double) -> some View {
        Circle()
            .stroke(color, lineWidth: 1.5)
            .frame(width: 14, height: 14)
            .scaleEffect(isAnimating ? 2.4 : 0.4)
            .opacity(isAnimating ? 0 : 0.7)
            .animation(
                reduceMotion ? nil : .easeOut(duration: 0.9).delay(delay).repeatForever(autoreverses: false),
                value: isAnimating
            )
    }
}
