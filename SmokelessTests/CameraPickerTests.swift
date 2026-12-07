//
//  CameraPickerTests.swift
//  Smokeless
//
//  Created by Baran Göcen on 7.12.2026.
//

import Testing
import UIKit
@testable import Smokeless

/// Kamera ekranının delegate'i. Gerçek kamera simülatörde yok; delegate metotları
/// sistem yerine testten çağrılıyor.
///
/// `@MainActor`: UIKit'in delegate protokolleri ana thread'de; test hedefinin
/// varsayılanı ise `nonisolated`.
@Suite("Kamera")
@MainActor
struct CameraPickerTests {

    /// Coordinator'ın sonuçlarını kaydeden küçük bir kutu.
    final class Recorder {
        var captured: [Data] = []
        var cancelCount = 0
    }

    private func makeCoordinator(_ recorder: Recorder) -> CameraPicker.Coordinator {
        CameraPicker.Coordinator(
            onCapture: { recorder.captured.append($0) },
            onCancel: { recorder.cancelCount += 1 }
        )
    }

    /// 40 × 20 noktalık düz renkli bir görüntü.
    private func makeImage() -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 40, height: 20), format: format)
            .image { context in
                UIColor.systemTeal.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 40, height: 20))
            }
    }

    @Test("Çekilen fotoğraf JPEG olarak veriliyor ve PhotoProcessor'dan geçiyor")
    func captureDeliversJPEG() throws {
        let recorder = Recorder()
        let coordinator = makeCoordinator(recorder)

        coordinator.imagePickerController(
            UIImagePickerController(),
            didFinishPickingMediaWithInfo: [.originalImage: makeImage()]
        )

        #expect(recorder.cancelCount == 0)
        let data = try #require(recorder.captured.first)
        // Bayt bayt karşılaştırmak yerine bir sonraki adımın kabul ettiğine bakıyoruz.
        let prepared = try PhotoProcessor.process(data)
        #expect(UIImage(data: prepared)?.size == CGSize(width: 40, height: 20))
    }

    @Test("Görüntü gelmezse vazgeçilmiş sayılıyor")
    func missingImageCancels() {
        let recorder = Recorder()
        makeCoordinator(recorder).imagePickerController(
            UIImagePickerController(),
            didFinishPickingMediaWithInfo: [:]
        )
        #expect(recorder.captured.isEmpty)
        #expect(recorder.cancelCount == 1)
    }

    @Test("Vazgeç'e basılınca yalnızca onCancel çağrılıyor")
    func cancelCallsOnCancel() {
        let recorder = Recorder()
        makeCoordinator(recorder).imagePickerControllerDidCancel(UIImagePickerController())
        #expect(recorder.captured.isEmpty)
        #expect(recorder.cancelCount == 1)
    }
}
