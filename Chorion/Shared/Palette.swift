import SwiftUI

/// Tokens from the locked mockup (index.html, picks: Ring, Mint, Gruppierte Liste).
enum Palette {
    static let screen = Color.black
    static let card = Color(red: 0x1C / 255, green: 0x1C / 255, blue: 0x1E / 255)
    static let card2 = Color(red: 0x2C / 255, green: 0x2C / 255, blue: 0x2E / 255)
    static let separator = Color(red: 84 / 255, green: 84 / 255, blue: 88 / 255).opacity(0.55)
    static let t1 = Color.white
    static let t2 = Color(red: 235 / 255, green: 235 / 255, blue: 245 / 255).opacity(0.62)
    static let t3 = Color(red: 235 / 255, green: 235 / 255, blue: 245 / 255).opacity(0.32)
    /// Under target.
    static let good = Color(red: 0x5F / 255, green: 0xE3 / 255, blue: 0xB9 / 255)
    /// Over target.
    static let bad = Color(red: 1, green: 0x6B / 255, blue: 0x4D / 255)
    static let grey = Color(red: 0x8E / 255, green: 0x8E / 255, blue: 0x93 / 255)

    static let cardRadius: CGFloat = 20
    static let buttonRadius: CGFloat = 16

    static func delta(_ d: Int) -> Color { d <= 0 ? good : bad }
}

enum Fmt {
    static let minus = "\u{2212}"

    /// 9:41
    static func ms(_ s: Int) -> String {
        let a = abs(s)
        return "\(a / 60):" + String(format: "%02d", a % 60)
    }

    /// 09:41
    static func mmss(_ s: Int) -> String {
        let a = abs(s)
        return String(format: "%02d:%02d", a / 60, a % 60)
    }

    /// −0:42 / +1:10
    static func delta(_ d: Int) -> String { (d < 0 ? minus : "+") + ms(d) }

    static func hhmm(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "de_DE")
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    /// Do, 20. Nov
    static func day(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) { return "Heute, " + hhmm(date) }
        let f = DateFormatter()
        f.locale = Locale(identifier: "de_DE")
        f.dateFormat = "EE, d. MMM"
        return f.string(from: date).replacingOccurrences(of: ".,", with: ",")
    }
}
