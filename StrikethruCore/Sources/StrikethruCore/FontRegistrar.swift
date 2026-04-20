import Foundation
import CoreText

public enum FontRegistrar {
    private static let ttfNames = [
        "Newsreader-Regular",
        "Newsreader-Italic",
        "Newsreader-Medium",
        "InterTight-Variable",
        "InterTight-Italic-Variable",
        "JetBrainsMono-Regular",
        "JetBrainsMono-Medium",
    ]

    public static func registerBundledFonts() {
        let bundle = Bundle.module
        let urls = ttfNames.compactMap { bundle.url(forResource: $0, withExtension: "ttf") }
        guard !urls.isEmpty else { return }

        var errors: Unmanaged<CFArray>?
        CTFontManagerRegisterFontsForURLs(urls as CFArray, .process, &errors)
    }
}
