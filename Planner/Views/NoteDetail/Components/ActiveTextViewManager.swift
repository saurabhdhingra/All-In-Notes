//
//  ActiveTextViewManager.swift
//  Planner
//
//  Created by Claude on 21/03/26.
//

import SwiftUI
import UIKit

/// Manages the currently active UITextView for rich text formatting
/// This allows the formatting toolbar to apply styles to the focused text view
@Observable
class ActiveTextViewManager {
    weak var activeTextView: UITextView?

    /// The id of the block currently being edited. Lets the editor insert new
    /// media right after where the user is typing, instead of at the very end.
    var activeBlockId: UUID?

    // MARK: - Formatting State (for toolbar highlighting)
    var isBoldActive: Bool = false
    var isItalicActive: Bool = false
    var isUnderlineActive: Bool = false

    // MARK: - Update Formatting State

    /// Call this when cursor position changes or text is selected to update active states
    func updateFormattingState() {
        guard let textView = activeTextView else {
            resetFormattingState()
            return
        }

        let typingAttrs = textView.typingAttributes

        // Check bold
        if let font = typingAttrs[.font] as? UIFont {
            isBoldActive = font.fontDescriptor.symbolicTraits.contains(.traitBold)
            isItalicActive = font.fontDescriptor.symbolicTraits.contains(.traitItalic)
        } else {
            isBoldActive = false
            isItalicActive = false
        }

        // Check underline
        isUnderlineActive = typingAttrs[.underlineStyle] != nil
    }

    private func resetFormattingState() {
        isBoldActive = false
        isItalicActive = false
        isUnderlineActive = false
    }

    // MARK: - Formatting Actions

    func toggleBold() {
        guard let textView = activeTextView else { return }
        toggleTrait(.traitBold, in: textView)
        isBoldActive.toggle()
    }

    func toggleItalic() {
        guard let textView = activeTextView else { return }
        toggleTrait(.traitItalic, in: textView)
        isItalicActive.toggle()
    }

    func toggleUnderline() {
        guard let textView = activeTextView else { return }

        let range = textView.selectedRange

        if range.length == 0 {
            // Toggle for typing attributes (future typing)
            var typingAttributes = textView.typingAttributes
            if typingAttributes[.underlineStyle] != nil {
                typingAttributes.removeValue(forKey: .underlineStyle)
                isUnderlineActive = false
            } else {
                typingAttributes[.underlineStyle] = NSUnderlineStyle.single.rawValue
                isUnderlineActive = true
            }
            textView.typingAttributes = typingAttributes
            return
        }

        // Apply to selected text
        let mutableAttrString = NSMutableAttributedString(attributedString: textView.attributedText)
        var hasUnderline = false

        mutableAttrString.enumerateAttribute(.underlineStyle, in: range) { value, _, _ in
            if value != nil {
                hasUnderline = true
            }
        }

        if hasUnderline {
            mutableAttrString.removeAttribute(.underlineStyle, range: range)
            isUnderlineActive = false
        } else {
            mutableAttrString.addAttribute(.underlineStyle, value: NSUnderlineStyle.single.rawValue, range: range)
            isUnderlineActive = true
        }

        textView.attributedText = mutableAttrString
        textView.selectedRange = range

        notifyTextChange(textView)
    }

    func insertBullet() {
        guard let textView = activeTextView else { return }

        let currentText = textView.text ?? ""
        let selectedRange = textView.selectedRange

        // Handle empty text case
        guard !currentText.isEmpty || selectedRange.location == 0 else {
            // Insert bullet at cursor for empty content
            let mutableAttrString = NSMutableAttributedString(attributedString: textView.attributedText)
            let bulletString = NSAttributedString(string: "• ", attributes: textView.typingAttributes)
            mutableAttrString.insert(bulletString, at: selectedRange.location)
            textView.attributedText = mutableAttrString
            textView.selectedRange = NSRange(location: selectedRange.location + 2, length: 0)
            notifyTextChange(textView)
            return
        }

        // Find the start of the current line
        let nsString = currentText as NSString
        let lineRange = nsString.lineRange(for: NSRange(location: min(selectedRange.location, currentText.count), length: 0))

        // Check if line already starts with bullet
        let lineStart = lineRange.location
        let lineText = nsString.substring(with: lineRange)

        let mutableAttrString = NSMutableAttributedString(attributedString: textView.attributedText)

        if lineText.hasPrefix("• ") {
            // Remove bullet
            mutableAttrString.deleteCharacters(in: NSRange(location: lineStart, length: 2))
            textView.attributedText = mutableAttrString
            textView.selectedRange = NSRange(location: max(0, selectedRange.location - 2), length: 0)
        } else {
            // Add bullet at start of line
            let bulletString = NSAttributedString(string: "• ", attributes: textView.typingAttributes)
            mutableAttrString.insert(bulletString, at: lineStart)
            textView.attributedText = mutableAttrString
            textView.selectedRange = NSRange(location: selectedRange.location + 2, length: 0)
        }

        notifyTextChange(textView)
    }

    // MARK: - Change Notification

    private func notifyTextChange(_ textView: UITextView) {
        textView.delegate?.textViewDidChange?(textView)
    }

    // MARK: - Private Helpers

    private func toggleTrait(_ trait: UIFontDescriptor.SymbolicTraits, in textView: UITextView) {
        let range = textView.selectedRange

        if range.length == 0 {
            // Toggle for typing attributes (future typing)
            var typingAttributes = textView.typingAttributes
            if let font = typingAttributes[.font] as? UIFont {
                let newFont = toggleFontTrait(font, trait: trait)
                typingAttributes[.font] = newFont
                textView.typingAttributes = typingAttributes
            }
            return
        }

        // Apply to selected text
        let mutableAttrString = NSMutableAttributedString(attributedString: textView.attributedText)

        mutableAttrString.enumerateAttribute(.font, in: range) { value, subRange, _ in
            if let font = value as? UIFont {
                let newFont = toggleFontTrait(font, trait: trait)
                mutableAttrString.addAttribute(.font, value: newFont, range: subRange)
            }
        }

        textView.attributedText = mutableAttrString
        textView.selectedRange = range

        // Update typing attributes to match the toggled state
        var typingAttributes = textView.typingAttributes
        if let font = typingAttributes[.font] as? UIFont {
            let newFont = toggleFontTrait(font, trait: trait)
            typingAttributes[.font] = newFont
            textView.typingAttributes = typingAttributes
        }

        notifyTextChange(textView)
    }

    private func toggleFontTrait(_ font: UIFont, trait: UIFontDescriptor.SymbolicTraits) -> UIFont {
        var traits = font.fontDescriptor.symbolicTraits

        if traits.contains(trait) {
            traits.remove(trait)
        } else {
            traits.insert(trait)
        }

        if let newDescriptor = font.fontDescriptor.withSymbolicTraits(traits) {
            return UIFont(descriptor: newDescriptor, size: font.pointSize)
        }

        return font
    }
}
