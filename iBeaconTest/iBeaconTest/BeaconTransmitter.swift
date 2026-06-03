//
//  BeaconTransmitter.swift
//  iBeaconTest
//

import Combine
import CoreBluetooth
import CoreLocation
import Foundation

/// 子機: iBeacon として BLE アドバタイズを行う
@MainActor
final class BeaconTransmitter: NSObject, ObservableObject {
    @Published private(set) var isAdvertising = false
    @Published var statusMessage = "待機中"

    private var peripheralManager: CBPeripheralManager?

    func start() {
        guard peripheralManager == nil else { return }
        statusMessage = "Bluetooth を準備中…"
        peripheralManager = CBPeripheralManager(delegate: self, queue: nil)
    }

    func stop() {
        peripheralManager?.stopAdvertising()
        peripheralManager = nil
        isAdvertising = false
        statusMessage = "停止しました"
    }

    private func beginAdvertising(with peripheral: CBPeripheralManager) {
        guard let uuid = UUID(uuidString: BeaconConfig.uuidString) else {
            statusMessage = "UUID の形式が不正です"
            return
        }

        let region = CLBeaconRegion(
            uuid: uuid,
            major: BeaconConfig.major,
            minor: BeaconConfig.minor,
            identifier: BeaconConfig.identifier
        )

        guard let advertisement = region.peripheralData(withMeasuredPower: nil) as? [String: Any] else {
            statusMessage = "アドバタイズデータの作成に失敗しました"
            return
        }

        peripheral.startAdvertising(advertisement)
        isAdvertising = true
        statusMessage = "iBeacon を送信中"
    }
}

extension BeaconTransmitter: CBPeripheralManagerDelegate {
    nonisolated func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager) {
        Task { @MainActor in
            switch peripheral.state {
            case .poweredOn:
                beginAdvertising(with: peripheral)
            case .poweredOff:
                isAdvertising = false
                statusMessage = "Bluetooth がオフです。設定でオンにしてください"
            case .unauthorized:
                isAdvertising = false
                statusMessage = "Bluetooth の使用が許可されていません"
            case .unsupported:
                isAdvertising = false
                statusMessage = "この端末は Bluetooth LE に対応していません"
            default:
                isAdvertising = false
                statusMessage = "Bluetooth の状態: \(peripheral.state.rawValue)"
            }
        }
    }
}
