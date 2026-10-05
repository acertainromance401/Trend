import SwiftUI
import UIKit

/// WAVY 브랜드 컬러 시스템.
/// 라이트/다크 모드에서 각각 다른 값을 쓰도록 UIColor의 dynamicProvider로 정의한다.
enum WavyColors {
    /// 브랜드 계열을 유지하며 회백색 배경의 작은 글자는 약간 진하게, 다크에서는 밝게 표시한다.
    static let primary = Color(uiColor: UIColor(dynamicProvider: { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0x9A / 255, green: 0xA3 / 255, blue: 0xFF / 255, alpha: 1)
            : UIColor(red: 0x53 / 255, green: 0x60 / 255, blue: 0xEB / 255, alpha: 1)
    }))

    /// 흰색 텍스트가 올라가는 버튼은 두 테마 모두 진한 브랜드색을 사용한다.
    static let primaryFill = Color(uiColor: UIColor(red: 0x58 / 255, green: 0x65 / 255, blue: 0xF2 / 255, alpha: 1))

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

    /// 작은 입력 횟수·그래프 설명에도 충분한 대비가 나도록 한 보조 텍스트.
    static let secondaryText = Color(uiColor: UIColor(dynamicProvider: { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor.secondaryLabel
            : UIColor(red: 0x62 / 255, green: 0x69 / 255, blue: 0x77 / 255, alpha: 1)
    }))

    /// 순위 상승 (#4CAF7D)
    static let rising = Color(uiColor: UIColor(red: 0x4C / 255, green: 0xAF / 255, blue: 0x7D / 255, alpha: 1))

    /// 순위 하락 (#EF6A6A)
    static let falling = Color(uiColor: UIColor(red: 0xEF / 255, green: 0x6A / 255, blue: 0x6A / 255, alpha: 1))
}
