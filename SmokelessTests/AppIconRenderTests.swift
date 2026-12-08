//
//  AppIconRenderTests.swift
//  SmokelessTests
//

import Testing
import SwiftUI
import UIKit
@testable import Smokeless

/// Uygulama ikonunu `AppIconArtwork`'ten üretir (Faz 10 Parça 9).
///
/// Asıl üretim yalnızca istendiğinde çalışıyor: testin her koşuda diske yazması
/// istenmeyen bir yan etki olurdu. Üretmek için:
///
///     TEST_RUNNER_RENDER_APP_ICON=/tam/yol/AppIcon.appiconset xcodebuild test ...
///
/// (`TEST_RUNNER_` öneki xcodebuild'in ortam değişkenini test sürecine geçirme yolu;
/// süreç önekiz `RENDER_APP_ICON` olarak görüyor.)
@Suite("Uygulama ikonu")
@MainActor
struct AppIconRenderTests {

    private nonisolated static let outputDirectory = ProcessInfo.processInfo.environment["RENDER_APP_ICON"]

    @Test("Üç görünüm de 1024 × 1024 ve opak üretiliyor")
    func rendersAllVariants() throws {
        for variant in IconFile.allCases {
            let image = try #require(Self.render(variant))
            #expect(image.size == CGSize(width: 1024, height: 1024))
            #expect(image.scale == 1)
        }
    }

    @Test("İkon PNG'lerini asset kataloğuna yazar", .enabled(if: outputDirectory != nil))
    func writeIconFiles() throws {
        let directory = URL(filePath: try #require(Self.outputDirectory))
        for variant in IconFile.allCases {
            let image = try #require(Self.render(variant))
            let data = try #require(image.pngData())
            try data.write(to: directory.appending(path: variant.fileName))
        }
    }

    enum IconFile: CaseIterable {
        case light, dark, tinted

        var fileName: String {
            switch self {
            case .light: "AppIcon-Light.png"
            case .dark: "AppIcon-Dark.png"
            case .tinted: "AppIcon-Tinted.png"
            }
        }
    }

    private static func render(_ file: IconFile) -> UIImage? {
        let view = AppIconArtwork(variant: file == .tinted ? .tinted : .standard)
            // Tinted da koyu şemada: Pofi'nin yer gölgesi açık şemada açık gri, gri
            // tona çevrilince bembeyaz bir leke oluyordu (sistem en parlak yeri en
            // güçlü boyuyor). Koyu şemada gölge koyu kalıyor.
            .environment(\.colorScheme, file == .light ? .light : .dark)
        let renderer = ImageRenderer(content: view)
        // Ekran ölçeği değil, tam 1024 piksel: App Store ve Xcode 1x istiyor.
        renderer.scale = 1
        // İkonda saydamlık olmamalı; opak üretim alfa kanalını da atıyor.
        renderer.isOpaque = true
        return renderer.uiImage
    }
}
