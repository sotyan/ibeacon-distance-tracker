//
//  BeaconReceiver.swift
//  iBeaconTest
//

import Combine
import CoreLocation
import Foundation

/// 親機: 共有 UUID の iBeacon を監視・レンジングする
@MainActor
final class BeaconReceiver: NSObject, ObservableObject {
    @Published private(set) var isMonitoring = false
    @Published var statusMessage = "待機中"
    @Published var proximityLabel = "—"
    @Published var accuracyText = "—"
    @Published var rssiText = "—"
    @Published var lastSeenText = "—"

    private let locationManager = CLLocationManager()
    private var beaconConstraint: CLBeaconIdentityConstraint?

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
    }

    func start() {
        guard let uuid = UUID(uuidString: BeaconConfig.uuidString) else {
            statusMessage = "UUID の形式が不正です"
            return
        }

        let constraint = CLBeaconIdentityConstraint(
            uuid: uuid,
            major: BeaconConfig.major,
            minor: BeaconConfig.minor
        )
        beaconConstraint = constraint

        let region = CLBeaconRegion(
            beaconIdentityConstraint: constraint,
            identifier: BeaconConfig.identifier
        )
        region.notifyOnEntry = true
        region.notifyOnExit = true

        locationManager.requestWhenInUseAuthorization()
        locationManager.startMonitoring(for: region)
        locationManager.startRangingBeacons(satisfying: constraint)
        isMonitoring = true
        statusMessage = "ビーコンを探索中…"
    }

    func stop() {
        if let constraint = beaconConstraint {
            locationManager.stopRangingBeacons(satisfying: constraint)
        }
        for region in locationManager.monitoredRegions {
            locationManager.stopMonitoring(for: region)
        }
        beaconConstraint = nil
        isMonitoring = false
        statusMessage = "停止しました"
        proximityLabel = "—"
        accuracyText = "—"
        rssiText = "—"
        lastSeenText = "—"
    }

    private func update(from beacon: CLBeacon?) {
        guard let beacon else {
            proximityLabel = "未検出"
            accuracyText = "—"
            rssiText = "—"
            return
        }

        proximityLabel = Self.proximityString(beacon.proximity)
        if beacon.accuracy >= 0 {
            accuracyText = String(format: "%.2f m", beacon.accuracy)
        } else {
            accuracyText = "測定不能"
        }
        rssiText = "\(beacon.rssi) dBm"
        lastSeenText = Self.formatDate(Date())
        statusMessage = "ビーコンを検出中"
    }

    private static func proximityString(_ proximity: CLProximity) -> String {
        switch proximity {
        case .immediate: "至近 (immediate)"
        case .near: "近い (near)"
        case .far: "遠い (far)"
        case .unknown: "不明"
        @unknown default: "不明"
        }
    }

    private static func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }
}

extension BeaconReceiver: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            switch manager.authorizationStatus {
            case .authorizedWhenInUse, .authorizedAlways:
                if isMonitoring {
                    statusMessage = "ビーコンを探索中…"
                }
            case .denied, .restricted:
                statusMessage = "位置情報の使用が許可されていません。設定アプリで許可してください"
            case .notDetermined:
                break
            @unknown default:
                break
            }
        }
    }

    nonisolated func locationManager(
        _ manager: CLLocationManager,
        didRange beacons: [CLBeacon],
        satisfying beaconConstraint: CLBeaconIdentityConstraint
    ) {
        let nearest = beacons.min { $0.accuracy >= 0 && ($1.accuracy < 0 || $0.accuracy < $1.accuracy) }
            ?? beacons.first
        Task { @MainActor in
            update(from: nearest)
        }
    }

    nonisolated func locationManager(
        _ manager: CLLocationManager,
        didFailWithError error: Error
    ) {
        Task { @MainActor in
            statusMessage = "エラー: \(error.localizedDescription)"
        }
    }

    nonisolated func locationManager(
        _ manager: CLLocationManager,
        monitoringDidFailFor region: CLRegion?,
        withError error: Error
    ) {
        Task { @MainActor in
            statusMessage = "監視エラー: \(error.localizedDescription)"
        }
    }

    nonisolated func locationManager(
        _ manager: CLLocationManager,
        didEnterRegion region: CLRegion
    ) {
        Task { @MainActor in
            statusMessage = "ビーコン領域に入りました"
        }
    }

    nonisolated func locationManager(
        _ manager: CLLocationManager,
        didExitRegion region: CLRegion
    ) {
        Task { @MainActor in
            statusMessage = "ビーコン領域から出ました"
            update(from: nil)
        }
    }
}
