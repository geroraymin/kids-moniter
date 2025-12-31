enum DeviceStatus { online, offline, connecting }

class Device {
  final String id;
  final String name;
  final String ipAddress;
  final String macAddress;
  final DeviceStatus status;
  final DateTime lastConnected;
  final int? batteryLevel;
  final String? currentApp;
  final String? thumbnailUrl;

  Device({
    required this.id,
    required this.name,
    required this.ipAddress,
    required this.macAddress,
    required this.status,
    required this.lastConnected,
    this.batteryLevel,
    this.currentApp,
    this.thumbnailUrl,
  });

  Device copyWith({
    String? id,
    String? name,
    String? ipAddress,
    String? macAddress,
    DeviceStatus? status,
    DateTime? lastConnected,
    int? batteryLevel,
    String? currentApp,
    String? thumbnailUrl,
  }) {
    return Device(
      id: id ?? this.id,
      name: name ?? this.name,
      ipAddress: ipAddress ?? this.ipAddress,
      macAddress: macAddress ?? this.macAddress,
      status: status ?? this.status,
      lastConnected: lastConnected ?? this.lastConnected,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      currentApp: currentApp ?? this.currentApp,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'ipAddress': ipAddress,
      'macAddress': macAddress,
      'status': status.toString().split('.').last,
      'lastConnected': lastConnected.toIso8601String(),
      'batteryLevel': batteryLevel,
      'currentApp': currentApp,
      'thumbnailUrl': thumbnailUrl,
    };
  }

  factory Device.fromJson(Map<String, dynamic> json) {
    return Device(
      id: json['id'] as String,
      name: json['name'] as String,
      ipAddress: json['ipAddress'] as String,
      macAddress: json['macAddress'] as String,
      status: DeviceStatus.values.firstWhere(
        (e) => e.toString().split('.').last == json['status'],
        orElse: () => DeviceStatus.offline,
      ),
      lastConnected: DateTime.parse(json['lastConnected'] as String),
      batteryLevel: json['batteryLevel'] as int?,
      currentApp: json['currentApp'] as String?,
      thumbnailUrl: json['thumbnailUrl'] as String?,
    );
  }
}
