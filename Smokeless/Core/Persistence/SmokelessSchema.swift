//
//  SmokelessSchema.swift
//  Smokeless
//
//  Created by Baran Göcen on 6.12.2026.
//

import Foundation
import SwiftData

// MARK: - Sürümler

/// Veritabanı şemasının 1. sürümü: Faz 1–8'deki modeller.
///
/// Bir `VersionedSchema` "şu sürümde veritabanında hangi modeller vardı" sorusunun
/// cevabı. SwiftData açtığı dosyanın hangi sürümde olduğunu modellerin yapısından
/// (alanlar, tipleri, ilişkiler) hesapladığı bir özetle buluyor; sürüm numarası
/// insanlar için.
///
/// Buradaki `CravingLog` ve `QuitAttempt` canlı sınıflar değil, bu enum'un içindeki
/// donmuş kopyalar (`SchemaV1+Models.swift`).
///
/// `nonisolated`: hedefin varsayılanı `MainActor`; şema tipleri ise veritabanı
/// kurulurken hangi thread'de olursa olsun okunabilmeli (testler ana thread'de değil).
nonisolated enum SchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [CravingLog.self, QuitAttempt.self]
    }
}

/// 2. sürüm (Faz 9): `QuitAttempt`'e bırakma günü fotoğrafı eklendi.
///
/// En son sürüm canlı sınıfları gösteriyor. Bir sonraki değişiklikte bu sürümün
/// sınıfları da `SchemaV1` gibi donmuş kopyaya taşınacak.
nonisolated enum SchemaV2: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(2, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [CravingLog.self, QuitAttempt.self]
    }
}

// MARK: - Göç planı

/// Sürümlerin sırası ve aralarındaki adımlar.
///
/// SwiftData dosyayı açarken önce dosyanın sürümünü `schemas` içinde arıyor, sonra
/// en sondaki sürüme gelene kadar `stages`'teki adımları sırayla uyguluyor. Dosya
/// zaten son sürümdeyse adım çalışmıyor.
nonisolated enum SmokelessMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [SchemaV1.self, SchemaV2.self]
    }

    static var stages: [MigrationStage] {
        [v1ToV2]
    }

    /// 1 → 2: yalnızca isteğe bağlı bir alan eklendi. Hafif (lightweight) göç bunu
    /// kendisi yapıyor: tabloya boş bir sütun ekleniyor, mevcut satırlarda `photo`
    /// `nil` kalıyor. Kod gerekmiyor.
    ///
    /// Hafif göçün yetmediği durumlar (zorunlu alan eklemek, veriyi dönüştürmek,
    /// tekrarları temizlemek) için `.custom(fromVersion:toVersion:willMigrate:didMigrate:)`
    /// var: eski ve yeni context'le kod çalıştırılıyor.
    static let v1ToV2 = MigrationStage.lightweight(
        fromVersion: SchemaV1.self,
        toVersion: SchemaV2.self
    )
}

// MARK: - Container

nonisolated extension ModelContainer {

    /// Uygulamanın veritabanı: en son şema sürümü ve göç planıyla.
    ///
    /// Uygulama, önizlemeler ve testler aynı yerden kursun diye tek fabrika.
    /// `configuration` dosyanın yerini belirliyor: varsayılanı uygulamanın kendi
    /// klasöründeki `default.store`; önizlemeler bellekte, testler geçici bir dosyada.
    static func smokeless(
        configuration: ModelConfiguration = ModelConfiguration()
    ) throws -> ModelContainer {
        try ModelContainer(
            for: Schema(versionedSchema: SchemaV2.self),
            migrationPlan: SmokelessMigrationPlan.self,
            configurations: configuration
        )
    }
}
