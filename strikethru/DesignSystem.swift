//
//  DesignSystem.swift
//  strikethru
//
//  Canvas-aligned palette + Newsreader / Inter Tight / JetBrains Mono typography.
//

import SwiftUI

extension Color {
    static let stPaper      = Color(red: 0.965, green: 0.957, blue: 0.937)  // #F6F4EF
    static let stPaperDeep  = Color(red: 0.933, green: 0.922, blue: 0.890)  // #EEEBE3
    static let stInk        = Color(red: 0.102, green: 0.094, blue: 0.086)  // #1A1816
    static let stInkSoft    = Color(red: 0.420, green: 0.408, blue: 0.384)  // #6B6862
    static let stInkFaint   = Color(red: 0.604, green: 0.588, blue: 0.565)  // #9A9690
    static let stLine       = Color(red: 0.902, green: 0.882, blue: 0.839)  // #E6E1D6
    static let stLineStrong = Color(red: 0.843, green: 0.824, blue: 0.784)  // #D7D2C8
    static let stAccent     = Color(red: 0.773, green: 0.196, blue: 0.102)  // #C5321A
    static let stHighlight  = Color(red: 0.953, green: 0.863, blue: 0.820)  // soft peach hover/active
}

enum STFont {
    static func serifTitle(_ size: CGFloat = 34) -> Font {
        .custom("Newsreader16pt-Regular", size: size)
    }
    static func serifMedium(_ size: CGFloat = 20) -> Font {
        .custom("Newsreader16pt-Medium", size: size)
    }
    static func mono(_ size: CGFloat = 10, weight: Font.Weight = .regular) -> Font {
        switch weight {
        case .medium, .semibold, .bold, .heavy, .black:
            return .custom("JetBrainsMono-Medium", size: size)
        default:
            return .custom("JetBrainsMono-Regular", size: size)
        }
    }
    static func body(_ size: CGFloat = 13, weight: Font.Weight = .regular) -> Font {
        switch weight {
        case .medium, .semibold, .bold, .heavy, .black:
            return .custom("InterTight-Medium", size: size)
        default:
            return .custom("InterTight-Regular", size: size)
        }
    }
    static func italic(_ size: CGFloat = 14) -> Font {
        .custom("Newsreader16pt-Italic", size: size)
    }
}

struct MonoLabel: View {
    let text: String
    var color: Color = .stInkSoft
    var size: CGFloat = 10

    var body: some View {
        Text(text.uppercased())
            .font(STFont.mono(size, weight: .regular))
            .tracking(1.2)
            .foregroundStyle(color)
    }
}

struct StrikethruLogo: View {
    var body: some View {
        HStack(spacing: 0) {
            Text("strike")
                .font(STFont.serifMedium(22))
                .foregroundStyle(Color.stInk)
            Text("thru")
                .font(STFont.serifMedium(22))
                .foregroundStyle(Color.stInk)
                .strikethrough(true, color: .stInk)
        }
    }
}
