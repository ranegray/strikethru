//
//  PlaceholderView.swift
//  strikethru
//
//  Placeholder view for sidebar sections not yet implemented
//  (Today, Upcoming, Anytime, Someday).
//

import SwiftUI

struct PlaceholderView: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                Text(title)
                    .font(STFont.serifTitle(38))
                    .foregroundStyle(Color.stInk)
                Text(subtitle)
                    .font(STFont.italic(14))
                    .foregroundStyle(Color.stInkSoft)
            }
            .padding(.horizontal, 24)
            .padding(.top, 40)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity, alignment: .leading)

            Spacer()

            VStack(spacing: 8) {
                MonoLabel(text: "COMING SOON", color: .stInkFaint, size: 10)
                Text("This view is part of the next build.")
                    .font(STFont.body(13))
                    .foregroundStyle(Color.stInkSoft)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            CaptureBar()
        }
        .background(Color.stPaper)
    }
}
