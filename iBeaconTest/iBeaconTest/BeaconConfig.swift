//
//  BeaconConfig.swift
//  iBeaconTest
//

import Foundation

/// 子機・親機で共有する iBeacon パラメータ（両方の端末で同じ値である必要があります）
enum BeaconConfig {
    static let uuidString = "E2C56DB5-DFFB-48D2-B060-D0F5A71096E0"
    static let major: UInt16 = 1
    static let minor: UInt16 = 1
    static let identifier = "jp.ac.aitech.iBeaconTest.beacon"
}
