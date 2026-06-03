//
//  ContentView.swift
//  iBeaconTest
//

import SwiftUI

enum AppMode: String, CaseIterable {
    case none
    case child
    case parent

    var title: String {
        switch self {
        case .none: "モードを選択"
        case .child: "子機（送信）"
        case .parent: "親機（受信）"
        }
    }
}

struct ContentView: View {
    @StateObject private var transmitter = BeaconTransmitter()
    @StateObject private var receiver = BeaconReceiver()
    @State private var mode: AppMode = .none

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                if mode == .none {
                    modeSelectionView
                } else {
                    activeModeView
                }
            }
            .padding()
            .navigationTitle("iBeacon Test")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if mode != .none {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("戻る") {
                            stopCurrentMode()
                            mode = .none
                        }
                    }
                }
            }
        }
    }

    private var modeSelectionView: some View {
        VStack(spacing: 20) {
            Text("2台の iPhone で同じアプリを使い、\n片方を子機・もう片方を親機にしてください。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                mode = .child
                transmitter.start()
            } label: {
                Label("子機モード", systemImage: "antenna.radiowaves.left.and.right")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            Button {
                mode = .parent
                receiver.start()
            } label: {
                Label("親機モード", systemImage: "location.circle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)

            beaconInfoCard
        }
    }

    private var activeModeView: some View {
        VStack(spacing: 16) {
            Text(mode.title)
                .font(.title2.bold())

            switch mode {
            case .child:
                childModeContent
            case .parent:
                parentModeContent
            case .none:
                EmptyView()
            }

            beaconInfoCard
        }
    }

    private var childModeContent: some View {
        VStack(spacing: 12) {
            Image(systemName: transmitter.isAdvertising ? "dot.radiowaves.left.and.right" : "hourglass")
                .font(.system(size: 48))
                .foregroundStyle(transmitter.isAdvertising ? .green : .orange)
                .symbolEffect(.pulse, isActive: transmitter.isAdvertising)

            Text(transmitter.statusMessage)
                .font(.body)
                .multilineTextAlignment(.center)

            Text("この画面を開いたままにしてください。\nアプリがバックグラウンドになると送信が止まることがあります。")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private var parentModeContent: some View {
        VStack(spacing: 12) {
            Image(systemName: receiver.proximityLabel.contains("未検出") ? "magnifyingglass" : "checkmark.circle.fill")
                .font(.system(size: 48))
                .foregroundStyle(receiver.proximityLabel.contains("未検出") ? .orange : .green)

            Text(receiver.statusMessage)
                .font(.body)
                .multilineTextAlignment(.center)

            GroupBox("検出結果") {
                VStack(alignment: .leading, spacing: 8) {
                    row("近接", receiver.proximityLabel)
                    row("推定距離", receiver.accuracyText)
                    row("RSSI", receiver.rssiText)
                    row("最終更新", receiver.lastSeenText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Text("Bluetooth と位置情報をオンにし、\n子機の iPhone で子機モードを開始してください。")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private var beaconInfoCard: some View {
        GroupBox("ビーコン設定（両端末で共通）") {
            VStack(alignment: .leading, spacing: 4) {
                Text("UUID")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(BeaconConfig.uuidString)
                    .font(.caption2)
                    .textSelection(.enabled)
                HStack {
                    Text("Major: \(BeaconConfig.major)")
                    Text("Minor: \(BeaconConfig.minor)")
                }
                .font(.caption)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
    }

    private func stopCurrentMode() {
        switch mode {
        case .child:
            transmitter.stop()
        case .parent:
            receiver.stop()
        case .none:
            break
        }
    }
}

#Preview {
    ContentView()
}
