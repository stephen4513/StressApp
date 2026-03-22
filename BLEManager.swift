import Foundation
import CoreBluetooth

final class BLEManager: NSObject, ObservableObject {
    
    // MARK: - UI State
    
    @Published var bluetoothState: String = "Unknown"
    @Published var connectionState: String = "Disconnected"
    @Published var stressState: StressState = .unknown
    @Published var latestRawMessage: String = "-"
    @Published var isScanning: Bool = false
    @Published var discoveredDevices: [CBPeripheral] = []
    
    // Turn this on for testing without the real device
    @Published var mockMode: Bool = true
    
    // MARK: - BLE
    
    private var centralManager: CBCentralManager!
    private var targetPeripheral: CBPeripheral?
    private var targetCharacteristic: CBCharacteristic?
    
    // MARK: - PLACEHOLDERS (replace later)
    
    private let targetDeviceName = "EmotiBit"
    private let serviceUUID = CBUUID(string: "XXXX")
    private let characteristicUUID = CBUUID(string: "YYYY")
    
    // MARK: - Init
    
    override init() {
        super.init()
        centralManager = CBCentralManager(delegate: self, queue: .main)
    }
    
    // MARK: - Public API
    
    func startScan() {
        guard !mockMode else {
            connectionState = "Mock Mode"
            return
        }
        
        guard centralManager.state == .poweredOn else {
            connectionState = "Bluetooth not ready"
            return
        }
        
        discoveredDevices.removeAll()
        isScanning = true
        connectionState = "Scanning..."
        
        centralManager.scanForPeripherals(withServices: nil, options: nil)
    }
    
    func stopScan() {
        guard !mockMode else { return }
        centralManager.stopScan()
        isScanning = false
        if connectionState == "Scanning..." {
            connectionState = "Disconnected"
        }
    }
    
    func connectToFirstMatchingDevice() {
        guard !mockMode else {
            connectionState = "Mock Mode"
            return
        }
        
        if let peripheral = discoveredDevices.first {
            targetPeripheral = peripheral
            connectionState = "Connecting..."
            centralManager.connect(peripheral, options: nil)
        }
    }
    
    func simulateStressed() {
        latestRawMessage = "stressed"
        stressState = .stressed
    }
    
    func simulateNotStressed() {
        latestRawMessage = "not_stressed"
        stressState = .notStressed
    }
    
    func clearState() {
        latestRawMessage = "-"
        stressState = .unknown
    }
    
    // MARK: - Parsing
    
    private func handleIncomingMessage(_ message: String) {
        let cleaned = message
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        
        latestRawMessage = cleaned
        
        switch cleaned {
        case "stressed":
            stressState = .stressed
        case "not_stressed":
            stressState = .notStressed
        default:
            stressState = .unknown
        }
    }
}

// MARK: - CBCentralManagerDelegate

extension BLEManager: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .unknown:
            bluetoothState = "Unknown"
        case .resetting:
            bluetoothState = "Resetting"
        case .unsupported:
            bluetoothState = "Unsupported"
        case .unauthorized:
            bluetoothState = "Unauthorized"
        case .poweredOff:
            bluetoothState = "Powered Off"
        case .poweredOn:
            bluetoothState = "Powered On"
        @unknown default:
            bluetoothState = "Unknown Future State"
        }
    }
    
    func centralManager(_ central: CBCentralManager,
                        didDiscover peripheral: CBPeripheral,
                        advertisementData: [String : Any],
                        rssi RSSI: NSNumber) {
        
        let name = peripheral.name ?? "Unnamed Device"
        
        if !discoveredDevices.contains(where: { $0.identifier == peripheral.identifier }) {
            discoveredDevices.append(peripheral)
        }
        
        if name.contains(targetDeviceName) {
            targetPeripheral = peripheral
            connectionState = "Found \(name)"
            stopScan()
            central.connect(peripheral, options: nil)
        }
    }
    
    func centralManager(_ central: CBCentralManager,
                        didConnect peripheral: CBPeripheral) {
        connectionState = "Connected to \(peripheral.name ?? "Device")"
        peripheral.delegate = self
        peripheral.discoverServices([serviceUUID])
    }
    
    func centralManager(_ central: CBCentralManager,
                        didFailToConnect peripheral: CBPeripheral,
                        error: Error?) {
        connectionState = "Failed to connect"
    }
    
    func centralManager(_ central: CBCentralManager,
                        didDisconnectPeripheral peripheral: CBPeripheral,
                        error: Error?) {
        connectionState = "Disconnected"
        stressState = .unknown
    }
}

// MARK: - CBPeripheralDelegate

extension BLEManager: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral,
                    didDiscoverServices error: Error?) {
        guard error == nil else {
            connectionState = "Service discovery failed"
            return
        }
        
        guard let services = peripheral.services else { return }
        
        for service in services where service.uuid == serviceUUID {
            peripheral.discoverCharacteristics([characteristicUUID], for: service)
        }
    }
    
    func peripheral(_ peripheral: CBPeripheral,
                    didDiscoverCharacteristicsFor service: CBService,
                    error: Error?) {
        guard error == nil else {
            connectionState = "Characteristic discovery failed"
            return
        }
        
        guard let characteristics = service.characteristics else { return }
        
        for characteristic in characteristics where characteristic.uuid == characteristicUUID {
            targetCharacteristic = characteristic
            peripheral.setNotifyValue(true, for: characteristic)
            connectionState = "Subscribed to data"
        }
    }
    
    func peripheral(_ peripheral: CBPeripheral,
                    didUpdateValueFor characteristic: CBCharacteristic,
                    error: Error?) {
        guard error == nil else {
            connectionState = "Update failed"
            return
        }
        
        guard let data = characteristic.value,
              let message = String(data: data, encoding: .utf8) else {
            latestRawMessage = "Unreadable data"
            stressState = .unknown
            return
        }
        
        handleIncomingMessage(message)
    }
}

// MARK: - StressState

enum StressState: String {
    case stressed = "Stressed"
    case notStressed = "Not Stressed"
    case unknown = "Unknown"
    
    var subtitle: String {
        switch self {
        case .stressed:
            return "High stress detected"
        case .notStressed:
            return "User appears calm"
        case .unknown:
            return "Waiting for valid data"
        }
    }
}