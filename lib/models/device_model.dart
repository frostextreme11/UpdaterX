
class DeviceModel {
  final String id;
  final String deviceName;
  final String? customName;
  final int batteryLevel;
  final DateTime lastSeen;
  final bool isOnline;
  final double? latitude;
  final double? longitude;
  final DateTime createdAt;

  DeviceModel({
    required this.id,
    required this.deviceName,
    this.customName,
    required this.batteryLevel,
    required this.lastSeen,
    required this.isOnline,
    this.latitude,
    this.longitude,
    required this.createdAt,
  });

  String get displayName => customName ?? deviceName;

  factory DeviceModel.fromJson(Map<String, dynamic> json) {
    return DeviceModel(
      id: json['id'] as String,
      deviceName: json['device_name'] as String,
      customName: json['custom_name'] as String?,
      batteryLevel: json['battery_level'] as int? ?? 0,
      lastSeen: DateTime.parse(json['last_seen'] as String),
      isOnline: json['is_online'] as bool? ?? false,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'device_name': deviceName,
      'custom_name': customName,
      'battery_level': batteryLevel,
      'last_seen': lastSeen.toIso8601String(),
      'is_online': isOnline,
      'latitude': latitude,
      'longitude': longitude,
      'created_at': createdAt.toIso8601String(),
    };
  }

  DeviceModel copyWith({
    String? id,
    String? deviceName,
    String? customName,
    int? batteryLevel,
    DateTime? lastSeen,
    bool? isOnline,
    double? latitude,
    double? longitude,
    DateTime? createdAt,
  }) {
    return DeviceModel(
      id: id ?? this.id,
      deviceName: deviceName ?? this.deviceName,
      customName: customName ?? this.customName,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      lastSeen: lastSeen ?? this.lastSeen,
      isOnline: isOnline ?? this.isOnline,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DeviceModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
