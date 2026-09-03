//
//  CravingDraft.swift
//  Smokeless
//

import Foundation

/// Formda doldurulan, henüz kaydedilmemiş istek kaydı.
///
/// Neden ayrı bir tip: `CravingLog` bir `@Model`, yani onu yaratır yaratmaz
/// veritabanına ait olur. Kullanıcı formu yarıda bırakırsa yarım kayıt kalır.
/// Taslak (draft) saf bir `struct` — doğrulamayı geçene kadar veritabanı haberdar değil.
nonisolated struct CravingDraft: Equatable, Sendable {
    var intensity: Int = 5
    var trigger: CravingTrigger = .other
    var resisted: Bool = true
    var note: String = ""

    static let maxNoteLength = 280
    static let intensityRange = 1...10

    /// Taslağı doğrular.
    ///
    /// `throws(CravingDraftError)` — **typed throws**, Swift 6'nın yeni özelliği.
    /// Klasik `throws` "herhangi bir hata atabilir" demek; bu ise "**yalnızca**
    /// `CravingDraftError` atabilir" diyor. Kazancı çağıran tarafta: `catch` bloğunda
    /// `error` doğrudan `CravingDraftError` tipinde geliyor, `as?` ile tip dönüşümü
    /// yapmana gerek kalmıyor.
    func validate() throws(CravingDraftError) {
        guard Self.intensityRange.contains(intensity) else {
            throw .intensityOutOfRange(intensity)
        }

        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count <= Self.maxNoteLength else {
            throw .noteTooLong(trimmed.count)
        }
    }

    /// Doğrulamayı geçerse kalıcı modeli üretir.
    ///
    /// Dikkat: burada yalnızca nesne yaratılıyor. `modelContext.insert(...)` çağrısı
    /// view'da yapılıyor — bu tip veritabanını tanımıyor.
    func makeLog(date: Date = .now) throws(CravingDraftError) -> CravingLog {
        try validate()

        return CravingLog(
            date: date,
            intensity: intensity,
            trigger: trigger,
            resisted: resisted,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }
}

/// Taslağın atabileceği hataların **tamamı**. Typed throws sayesinde derleyici
/// bu listenin dışına çıkılamayacağını garanti ediyor.
nonisolated enum CravingDraftError: Error, Equatable {
    case intensityOutOfRange(Int)
    case noteTooLong(Int)

    var message: LocalizedStringResource {
        switch self {
        case .intensityOutOfRange(let value):
            "Şiddet 1 ile 10 arasında olmalı (girilen: \(value))."
        case .noteTooLong(let count):
            "Not en fazla \(CravingDraft.maxNoteLength) karakter olabilir (şu an \(count))."
        }
    }
}
