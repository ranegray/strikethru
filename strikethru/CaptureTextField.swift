//
//  CaptureTextField.swift
//  strikethru
//
//  AppKit-backed text field that keeps first responder on Return.
//  SwiftUI's TextField blurs on Return in WindowGroup contexts; this gives us
//  explicit control so ⏎ can queue the next capture without losing focus.
//

import SwiftUI
import AppKit

/// AppKit-backed capture field. The NSTextField's stringValue is the source of truth
/// for the in-progress text — we intentionally don't round-trip through a SwiftUI @Binding,
/// which was causing focus and keystroke races when the binding updated mid-typing.
struct CaptureTextField: NSViewRepresentable {
    var placeholder: String
    var font: NSFont
    var textColor: NSColor = NSColor(Color.stInk)
    var placeholderColor: NSColor = NSColor(Color.stInkFaint)
    var onTextChange: (String) -> Void = { _ in }
    var onReturn: (String) -> Void
    var onCommandReturn: (String) -> Void

    func makeNSView(context: Context) -> CaptureNSTextField {
        let field = CaptureNSTextField()
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = font
        field.textColor = textColor
        field.delegate = context.coordinator
        field.cell?.usesSingleLineMode = true
        field.cell?.lineBreakMode = .byTruncatingTail
        applyPlaceholder(on: field)
        context.coordinator.bind(to: field)
        DispatchQueue.main.async { [weak field] in
            field?.window?.makeFirstResponder(field)
        }
        return field
    }

    func updateNSView(_ nsView: CaptureNSTextField, context: Context) {
        if nsView.font != font {
            nsView.font = font
        }
        if nsView.textColor != textColor {
            nsView.textColor = textColor
        }
        applyPlaceholder(on: nsView)
        context.coordinator.parent = self
        context.coordinator.bind(to: nsView)
    }

    private func applyPlaceholder(on field: NSTextField) {
        let attrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: placeholderColor,
            .font: font,
        ]
        field.placeholderAttributedString = NSAttributedString(string: placeholder, attributes: attrs)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: CaptureTextField

        init(parent: CaptureTextField) {
            self.parent = parent
        }

        func bind(to field: CaptureNSTextField) {
            field.onCommandReturn = { [weak self, weak field] in
                guard let self, let field else { return }
                let value = field.stringValue
                field.stringValue = ""
                self.parent.onTextChange("")
                self.parent.onCommandReturn(value)
            }
        }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            parent.onTextChange(field.stringValue)
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            guard commandSelector == #selector(NSResponder.insertNewline(_:)),
                  let field = control as? NSTextField else {
                return false
            }
            let value = field.stringValue
            field.stringValue = ""
            parent.onTextChange("")
            parent.onReturn(value)
            return true
        }
    }
}

/// NSTextField subclass that intercepts ⌘Return before the field editor sees it.
final class CaptureNSTextField: NSTextField {
    var onCommandReturn: (() -> Void)?

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if event.type == .keyDown,
           flags.contains(.command),
           !flags.contains(.option),
           !flags.contains(.control),
           event.keyCode == 36 /* Return */ || event.charactersIgnoringModifiers == "\r" {
            onCommandReturn?()
            return true
        }
        return super.performKeyEquivalent(with: event)
    }
}
