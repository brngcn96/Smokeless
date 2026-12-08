//
//  JournalSections.swift
//  Smokeless
//

import Foundation

/// Günlüğü güne göre bölümler: "Bugün", "Dün", "5 Ara Cuma". Satırda yalnızca saat
/// yazıyor; tarih bölüm başlığında. Saf ve testli (`CravingSessionTests`).
nonisolated enum JournalSections {
    /// Sıralı öğeleri (en yeniden eskiye) gün gün gruplar; sıra korunur.
    static func group<Item>(
        _ items: [Item],
        date: (Item) -> Date,
        calendar: Calendar = .current
    ) -> [(day: Date, items: [Item])] {
        var sections: [(day: Date, items: [Item])] = []
        for item in items {
            let day = calendar.startOfDay(for: date(item))
            if sections.last?.day == day {
                sections[sections.count - 1].items.append(item)
            } else {
                sections.append((day, [item]))
            }
        }
        return sections
    }

    /// Bölüm başlığı: bugün ve dün sözle, gerisi gün ay ve haftanın günü.
    static func title(
        for day: Date,
        now: Date = .now,
        calendar: Calendar = .current,
        locale: Locale = .autoupdatingCurrent
    ) -> String {
        if calendar.isDate(day, inSameDayAs: now) {
            return String(localized: "Bugün", locale: locale)
        }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           calendar.isDate(day, inSameDayAs: yesterday) {
            return String(localized: "Dün", locale: locale)
        }
        var style = Date.FormatStyle(date: .omitted, time: .omitted, locale: locale, calendar: calendar)
            .day().month(.abbreviated).weekday(.wide)
        // Farklı yıldaysa yılı da yaz.
        if !calendar.isDate(day, equalTo: now, toGranularity: .year) {
            style = style.year()
        }
        return day.formatted(style)
    }
}
