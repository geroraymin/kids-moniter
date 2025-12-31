enum VideoQuality { high, medium, low }
enum ControlMode { full, viewOnly }

class DeviceSettings {
  final VideoQuality videoQuality;
  final ControlMode controlMode;
  final double gestureSensitivity;
  final bool autoConnect;

  const DeviceSettings({
    this.videoQuality = VideoQuality.medium,
    this.controlMode = ControlMode.full,
    this.gestureSensitivity = 0.8,
    this.autoConnect = true,
  });

  DeviceSettings copyWith({
    VideoQuality? videoQuality,
    ControlMode? controlMode,
    double? gestureSensitivity,
    bool? autoConnect,
  }) {
    return DeviceSettings(
      videoQuality: videoQuality ?? this.videoQuality,
      controlMode: controlMode ?? this.controlMode,
      gestureSensitivity: gestureSensitivity ?? this.gestureSensitivity,
      autoConnect: autoConnect ?? this.autoConnect,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'videoQuality': videoQuality.toString().split('.').last,
      'controlMode': controlMode.toString().split('.').last,
      'gestureSensitivity': gestureSensitivity,
      'autoConnect': autoConnect,
    };
  }

  factory DeviceSettings.fromJson(Map<String, dynamic> json) {
    return DeviceSettings(
      videoQuality: VideoQuality.values.firstWhere(
        (e) => e.toString().split('.').last == json['videoQuality'],
        orElse: () => VideoQuality.medium,
      ),
      controlMode: ControlMode.values.firstWhere(
        (e) => e.toString().split('.').last == json['controlMode'],
        orElse: () => ControlMode.full,
      ),
      gestureSensitivity: (json['gestureSensitivity'] as num?)?.toDouble() ?? 0.8,
      autoConnect: json['autoConnect'] as bool? ?? true,
    );
  }
}
