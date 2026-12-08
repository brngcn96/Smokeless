//
//  SVGPath.swift
//  Smokeless
//

import SwiftUI

/// Figma'dan gelen SVG `d` yollarını SwiftUI `Path`'e çevirir. Pofi'nin şekilleri
/// Figma'daki betikte SVG olarak yazılmış; aynı sayıları burada kopyalayıp elle
/// `addCurve`'e çevirmek yerine yolu olduğu gibi okuyoruz, iki taraf birebir kalıyor.
///
/// Yalnızca Pofi'nin kullandığı mutlak komutlar: `M` (taşı), `L` (çizgi), `C` (kübik
/// eğri), `Q` (karesel eğri), `Z` (kapat). Bir komuttan sonra gelen ek sayı grupları
/// aynı komutun tekrarı sayılır (`M`'den sonrakiler `L`), SVG'deki gibi.
nonisolated enum SVGPath {
    static func parse(_ d: String) -> Path {
        var path = Path()
        var tokens = tokenize(d)[...]
        var command: Character = "M"

        func number() -> CGFloat? {
            guard case .number(let value)? = tokens.first else { return nil }
            tokens.removeFirst()
            return value
        }
        func point() -> CGPoint? {
            guard let x = number(), let y = number() else { return nil }
            return CGPoint(x: x, y: y)
        }

        while let token = tokens.first {
            if case .command(let c) = token {
                command = c
                tokens.removeFirst()
                if c == "Z" {
                    path.closeSubpath()
                    continue
                }
            }
            switch command {
            case "M":
                guard let p = point() else { return path }
                path.move(to: p)
                command = "L"
            case "L":
                guard let p = point() else { return path }
                path.addLine(to: p)
            case "C":
                guard let c1 = point(), let c2 = point(), let p = point() else { return path }
                path.addCurve(to: p, control1: c1, control2: c2)
            case "Q":
                guard let c = point(), let p = point() else { return path }
                path.addQuadCurve(to: p, control: c)
            default:
                // Desteklenmeyen komut: yolu yarım bırakmak yerine burada dur.
                // Testler Pofi'nin bütün yollarının sonuna kadar okunduğuna bakıyor.
                return path
            }
        }
        return path
    }

    enum Token: Equatable {
        case command(Character)
        case number(CGFloat)
    }

    /// "M77 52 C77 46-72.5 42Z" → [M, 77, 52, C, 77, 46, -72.5, 42, Z].
    /// Sayılar boşluk, virgül ya da eksi işaretiyle ayrılabiliyor.
    static func tokenize(_ d: String) -> [Token] {
        var tokens: [Token] = []
        var current = ""

        func flush() {
            if let value = Double(current) { tokens.append(.number(CGFloat(value))) }
            current = ""
        }

        for character in d {
            if character.isLetter && character != "e" {
                flush()
                tokens.append(.command(character))
            } else if character == " " || character == "," || character == "\n" {
                flush()
            } else if character == "-" && !current.isEmpty && current.last != "e" {
                flush()
                current = "-"
            } else {
                current.append(character)
            }
        }
        flush()
        return tokens
    }
}
