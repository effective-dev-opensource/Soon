import AppKit

enum MenuText {
    static let rowWidth: CGFloat = 320
    static let statusWidth: CGFloat = 260
    static let menuFont = NSFont.menuFont(ofSize: 0)
    static let statusFont = NSFont.monospacedDigitSystemFont(ofSize: 16, weight: .semibold)

    static func singleLine(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    static func status(title: String, countdown: String) -> String {
        let suffix = " · \(countdown)"
        let available = statusWidth - width(suffix, font: statusFont)
        return truncated(singleLine(title), to: available, font: statusFont) + suffix
    }

    struct Row {
        let title: String
        let continuation: String?

        // Plain menu titles flatten newlines. An attributed title preserves the
        // line break without applying AppKit's smaller subtitle style.
        var attributedTitle: AttributedString {
            let text = [title, continuation].compactMap { $0 }.joined(separator: "\n")
            return AttributedString(NSAttributedString(string: text, attributes: [.font: menuFont]))
        }
    }

    static func row(title: String, location: String? = nil, prefix: String = "", suffix: String = "") -> Row {
        let room = singleLine(location ?? "")
        let detail = room.isEmpty ? "" : " (\(truncated(room, to: rowWidth / 3, font: menuFont)))"
        let name = singleLine(title)
        let tail = detail + suffix
        let full = prefix + name + tail
        if width(full, font: menuFont) <= rowWidth {
            return Row(title: full, continuation: nil)
        }

        let available = rowWidth - width(prefix, font: menuFont)
        let first = fittingPrefix(name, width: available, font: menuFont)
        var split = first.endIndex
        if split < name.endIndex, !name[split].isWhitespace,
           let space = first.lastIndex(of: " "),
           width(String(first[..<space]), font: menuFont) >= available * 0.6 {
            split = space
        }
        let rest = name[split...].trimmingCharacters(in: .whitespaces)
        let second = truncated(rest, to: rowWidth - width(tail, font: menuFont), font: menuFont)
        return Row(title: prefix + name[..<split], continuation: (second + tail).trimmingCharacters(in: .whitespaces))
    }

    private static func truncated(_ text: String, to limit: CGFloat, font: NSFont) -> String {
        if width(text, font: font) <= limit { return text }
        let prefix = fittingPrefix(text, width: limit - width("…", font: font), font: font)
        return prefix.trimmingCharacters(in: .whitespaces) + "…"
    }

    private static func fittingPrefix(_ text: String, width limit: CGFloat, font: NSFont) -> Substring {
        var low = 0
        var high = text.prefix(512).count
        while low < high {
            let mid = (low + high + 1) / 2
            if width(String(text.prefix(mid)), font: font) <= limit {
                low = mid
            } else {
                high = mid - 1
            }
        }
        return text.prefix(low)
    }

    private static func width(_ text: String, font: NSFont) -> CGFloat {
        ceil((text as NSString).size(withAttributes: [.font: font]).width)
    }
}
