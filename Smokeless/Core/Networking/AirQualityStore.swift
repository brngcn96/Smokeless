//
//  AirQualityStore.swift
//  Smokeless
//

import Foundation

/// Hava kalitesi verisinin durumunu tutan model. `MotivationStore` ile aynı desen.
@Observable
final class AirQualityStore {

    enum State: Equatable {
        case idle
        case loading
        case loaded([AirQualityPoint])
        case failed(NetworkError)
    }

    private(set) var state: State = .idle

    /// Hiç değişmiyor; view'ların izlemesinin anlamı yok.
    @ObservationIgnored private let service: any AirQualityService

    init(service: any AirQualityService = LiveAirQualityService()) {
        self.service = service
    }

    func loadIfNeeded(latitude: Double, longitude: Double) async {
        guard case .idle = state else { return }
        await reload(latitude: latitude, longitude: longitude)
    }

    func reload(latitude: Double, longitude: Double) async {
        state = .loading
        do {
            let points = try await service.hourlyReport(latitude: latitude, longitude: longitude)
            state = .loaded(points)
        } catch {
            // İptal hata değil: kullanıcı ekrandan çıktığı için oldu.
            state = error == .cancelled ? .idle : .failed(error)
        }
    }
}
