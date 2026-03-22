import SwiftUI

struct ContentView: View {
    @StateObject private var ble = BLEManager()
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                
                VStack(spacing: 8) {
                    Text("EmotiBit Stress Monitor")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("V1 BLE Prototype")
                        .foregroundColor(.secondary)
                }
                
                VStack(spacing: 12) {
                    infoRow(title: "Bluetooth", value: ble.bluetoothState)
                    infoRow(title: "Connection", value: ble.connectionState)
                    infoRow(title: "Raw Message", value: ble.latestRawMessage)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(16)
                
                VStack(spacing: 12) {
                    Circle()
                        .fill(statusColor)
                        .frame(width: 120, height: 120)
                        .overlay(
                            Circle()
                                .stroke(Color.black.opacity(0.08), lineWidth: 1)
                        )
                    
                    Text(ble.stressState.rawValue)
                        .font(.title)
                        .fontWeight(.semibold)
                    
                    Text(ble.stressState.subtitle)
                        .foregroundColor(.secondary)
                }
                .padding()
                
                Toggle("Mock Mode", isOn: $ble.mockMode)
                    .padding(.horizontal)
                
                if ble.mockMode {
                    VStack(spacing: 12) {
                        Button("Simulate STRESSED") {
                            ble.simulateStressed()
                        }
                        .buttonStyle(.borderedProminent)
                        
                        Button("Simulate NOT STRESSED") {
                            ble.simulateNotStressed()
                        }
                        .buttonStyle(.bordered)
                        
                        Button("Clear") {
                            ble.clearState()
                        }
                        .buttonStyle(.bordered)
                    }
                } else {
                    VStack(spacing: 12) {
                        Button(ble.isScanning ? "Scanning..." : "Start Scan") {
                            ble.startScan()
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(ble.isScanning)
                        
                        Button("Stop Scan") {
                            ble.stopScan()
                        }
                        .buttonStyle(.bordered)
                        
                        Button("Connect First Found Device") {
                            ble.connectToFirstMatchingDevice()
                        }
                        .buttonStyle(.bordered)
                    }
                }
                
                Spacer()
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    private var statusColor: Color {
        switch ble.stressState {
        case .stressed:
            return .red
        case .notStressed:
            return .green
        case .unknown:
            return .gray
        }
    }
    
    private func infoRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .fontWeight(.medium)
            Spacer()
            Text(value)
                .foregroundColor(.secondary)
        }
    }
}