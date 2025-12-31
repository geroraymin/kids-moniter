import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import '../models/device.dart';
import '../models/device_settings.dart';

class DeviceProvider with ChangeNotifier {
  final Box _devicesBox = Hive.box('devices');
  final Box _settingsBox = Hive.box('settings');
  
  List<Device> _devices = [];
  DeviceSettings _settings = const DeviceSettings();
  String? _selectedDeviceId;

  List<Device> get devices => _devices;
  DeviceSettings get settings => _settings;
  String? get selectedDeviceId => _selectedDeviceId;
  
  int get onlineDevicesCount => 
      _devices.where((d) => d.status == DeviceStatus.online).length;

  DeviceProvider() {
    _loadDevices();
    _loadSettings();
    _initializeMockData();
  }
  
  void _initializeMockData() {
    // 첫 실행 시 샘플 데이터 추가
    if (_devices.isEmpty) {
      _devices = [
        Device(
          id: 'device_001',
          name: '유진이 폰',
          ipAddress: '192.168.1.100',
          macAddress: 'AA:BB:CC:DD:EE:01',
          status: DeviceStatus.online,
          lastConnected: DateTime.now().subtract(const Duration(minutes: 5)),
          batteryLevel: 85,
          currentApp: 'YouTube Kids',
        ),
        Device(
          id: 'device_002',
          name: '서준이 태블릿',
          ipAddress: '192.168.1.101',
          macAddress: 'AA:BB:CC:DD:EE:02',
          status: DeviceStatus.online,
          lastConnected: DateTime.now().subtract(const Duration(minutes: 2)),
          batteryLevel: 62,
          currentApp: '카카오톡',
        ),
        Device(
          id: 'device_003',
          name: '민서 스마트폰',
          ipAddress: '192.168.1.102',
          macAddress: 'AA:BB:CC:DD:EE:03',
          status: DeviceStatus.offline,
          lastConnected: DateTime.now().subtract(const Duration(hours: 3)),
          batteryLevel: 15,
        ),
      ];
      _saveDevices();
      notifyListeners();
    }
  }

  void _loadDevices() {
    final devicesData = _devicesBox.get('devicesList', defaultValue: []);
    if (devicesData is List) {
      _devices = devicesData
          .map((json) => Device.fromJson(Map<String, dynamic>.from(json as Map)))
          .toList();
    }
    notifyListeners();
  }

  void _loadSettings() {
    final settingsData = _settingsBox.get('appSettings');
    if (settingsData != null) {
      _settings = DeviceSettings.fromJson(
        Map<String, dynamic>.from(settingsData as Map),
      );
    }
    notifyListeners();
  }

  Future<void> _saveDevices() async {
    final devicesJson = _devices.map((d) => d.toJson()).toList();
    await _devicesBox.put('devicesList', devicesJson);
  }

  Future<void> _saveSettings() async {
    await _settingsBox.put('appSettings', _settings.toJson());
  }

  void addDevice(Device device) {
    _devices.add(device);
    _saveDevices();
    notifyListeners();
  }

  void removeDevice(String deviceId) {
    _devices.removeWhere((d) => d.id == deviceId);
    _saveDevices();
    notifyListeners();
  }

  void updateDevice(Device device) {
    final index = _devices.indexWhere((d) => d.id == device.id);
    if (index != -1) {
      _devices[index] = device;
      _saveDevices();
      notifyListeners();
    }
  }

  void updateDeviceStatus(String deviceId, DeviceStatus status) {
    final index = _devices.indexWhere((d) => d.id == deviceId);
    if (index != -1) {
      _devices[index] = _devices[index].copyWith(
        status: status,
        lastConnected: DateTime.now(),
      );
      _saveDevices();
      notifyListeners();
    }
  }

  void pauseAllDevices() {
    for (var i = 0; i < _devices.length; i++) {
      if (_devices[i].status == DeviceStatus.online) {
        _devices[i] = _devices[i].copyWith(status: DeviceStatus.offline);
      }
    }
    _saveDevices();
    notifyListeners();
  }

  void setSelectedDeviceId(String? deviceId) {
    _selectedDeviceId = deviceId;
    notifyListeners();
  }

  void updateSettings(DeviceSettings settings) {
    _settings = settings;
    _saveSettings();
    notifyListeners();
  }

  Device? getDeviceById(String deviceId) {
    try {
      return _devices.firstWhere((d) => d.id == deviceId);
    } catch (e) {
      return null;
    }
  }
}
