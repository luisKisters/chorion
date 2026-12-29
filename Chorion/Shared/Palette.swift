import SwiftUI

/// Tokens from the locked mockup (`design/mockup-v2`). Views take every colour, size and radius from here.
enum Palette {
    static let screen = Color.black
    static let card = Color(hex: 0x161616)
    static let raise = Color(hex: 0x262626)
    static let press = Color(hex: 0x4A4A4A)
    static let hair = Color.white.opacity(0.09)
    static let fg = Color.white
    static let fg2 = Color(hex: 0xA6A6A6)
    static let placeholder = Color(hex: 0x6B6B6B)
    static let mark = Color(hex: 0x4D4D4D)
    /// Running or done.
    static let mint = Color(hex: 0x5FE3B9)
    static let mintDeep = Color(hex: 0x1B5646)
    /// Over time.
    static let hot = Color(hex: 0xFF6B4D)
    static let hotDeep = Color(hex: 0x7D2B1C)
    /// Controls and text on top of the coloured level of the timer.
    static let overlay = Color.white.opacity(0.14)
    static let onLevel = Color.white.opacity(0.78)
}

enum Layout {
    /// The system margin, so cards and buttons share the edge of the navigation title.
    static let gutter: CGFloat = 16
    static let pad: CGFloat = 16
    static let radius: CGFloat = 22
    static let button: CGFloat = 52
    static let circle: CGFloat = 44
    static let play: CGFloat = 36
    static let row: CGFloat = 60
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

enum Fmt {
    static let minus = "\u{2212}"
    private static let de = Locale(identifier: "de_DE")

    /// 9:41
    static func ms(_ s: Int) -> String {
        let a = abs(s)
        return "\(a / 60):" + String(format: "%02d", a % 60)
    }

    /// −0:42 or +1:10
    static func delta(_ d: Int) -> String { (d <= 0 ? minus : "+") + ms(d) }

    /// 5 Min, or "neu" without a time
    static func min(_ s: Int?) -> String { s.map { "\(max(1, Int((Double($0) / 60).rounded()))) Min" } ?? "neu" }

    /// 1 Std 12 Min
    static func dur(_ s: Int) -> String {
        let m = s > 0 ? max(1, Int((Double(s) / 60).rounded())) : 0
        if m < 60 { return "\(m) Min" }
        return "\(m / 60) Std" + (m % 60 == 0 ? "" : " \(m % 60) Min")
    }

    static func count(_ n: Int, _ one: String, _ many: String) -> String { "\(n) \(n == 1 ? one : many)" }

    static func ago(_ date: Date, now: Date = .now) -> String {
        let c = Calendar.current
        let d = c.dateComponents([.day], from: c.startOfDay(for: date), to: c.startOfDay(for: now)).day ?? 0
        return d <= 0 ? "heute" : d == 1 ? "gestern" : "vor \(d) Tagen"
    }

    static func hhmm(_ date: Date) -> String { date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).locale(de)) }
    /// Do., 17. Dez.
    static func day(_ date: Date) -> String { date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).locale(de)) }
    /// 17. Dez.
    static func dayMonth(_ date: Date) -> String { date.formatted(.dateTime.day().month(.abbreviated).locale(de)) }
    /// 17.12.
    static func short(_ date: Date) -> String { date.formatted(.dateTime.day().month(.defaultDigits).locale(de)) }
    /// Do
    static func weekday(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).locale(de)).replacingOccurrences(of: ".", with: "")
    }
}
