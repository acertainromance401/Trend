import SwiftUI
import UIKit

/// WAVY 브랜드 컬러 시스템.
/// 라이트/다크 모드에서 각각 다른 값을 쓰도록 UIColor의 dynamicProvider로 정의한다.
enum WavyColors {
    /// 브랜드 포인트 컬러 (#5865F2) — 라이트/다크 공통으로 유지한다.
    static let primary = Color(uiColor: UIColor(dynamicProvider: { _ in
        UIColor(red: 0x58 / 255, green: 0x65 / 255, blue: 0xF2 / 255, alpha: 1)
    }))

    /// 화면 배경. 라이트: 아주 옅은 회백색(#F8F9FC), 다크: 시스템 기본 검정 계열.
    static let background = Color(uiColor: UIColor(dynamicProvider: { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor.systemBackground
            : UIColor(red: 0xF8 / 255, green: 0xF9 / 255, blue: 0xFC / 255, alpha: 1)
    }))

    /// 카드/입력창 배경. 라이트: 흰색, 다크: 시스템 세컨더리 배경.
    static let card = Color(uiColor: UIColor(dynamicProvider: { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor.secondarySystemBackground
            : UIColor.white
    }))

    /// 본문 텍스트. 라이트: #111318, 다크: 흰색에 가까운 시스템 라벨.
    static let text = Color(uiColor: UIColor(dynamicProvider: { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor.label
            : UIColor(red: 0x11 / 255, green: 0x13 / 255, blue: 0x18 / 255, alpha: 1)
    }))

    /// 보조 텍스트 (#8A8F9C 기준, 다크에서는 시스템 세컨더리 라벨).
    static let secondaryText = Color(uiColor: UIColor(dynamicProvider: { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor.secondaryLabel
            : UIColor(red: 0x8A / 255, green: 0x8F / 255, blue: 0x9C / 255, alpha: 1)
    }))

    /// 순위 상승 (#4CAF7D)
    static let rising = Color(uiColor: UIColor(red: 0x4C / 255, green: 0xAF / 255, blue: 0x7D / 255, alpha: 1))

    /// 순위 하락 (#EF6A6A)
    static let falling = Color(uiColor: UIColor(red: 0xEF / 255, green: 0x6A / 255, blue: 0x6A / 255, alpha: 1))
}
