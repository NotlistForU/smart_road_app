class VehicleModel {
  final int? id;
  final int? vehicleApiId;
  final int? versionId;
  final String? vehicleNickName;
  final String? brandName;
  final String? modelName;
  final String? versionName;
  final int? modelYear;
  final String vehicleType; // COMBUSTION, ELECTRIC, PLUGIN_HYBRID
  final String? fuelCategory; // 'FLEX', 'GASOLINE', 'ETHANOL', 'DIESEL'
  final double? tankCapacity;
  final double? batteryCapacity;
  final double mileage;
  final bool active;
  final bool synced;

  VehicleModel({
    this.id,
    this.vehicleApiId,
    this.vehicleNickName,
    required this.versionId,
    this.brandName,
    this.modelName,
    this.versionName,
    this.modelYear,
    required this.vehicleType,
    this.fuelCategory,
    this.tankCapacity,
    this.batteryCapacity,
    this.mileage = 0.0,
    this.active = true,
    this.synced = false,
  });

  String get fullName {
    final parts = [
      brandName,
      modelName,
      versionName,
    ].where((e) => e != null && e.isNotEmpty).toList();
    return parts.isEmpty ? 'Veículo #$versionId' : parts.join(' ');
  }

  String get displayName {
    final nickName = vehicleNickName?.trim();
    if (nickName != null && nickName.isNotEmpty) return nickName;
    return fullName;
  }

  VehicleModel copyWith({
    int? id,
    int? vehicleApiId,
    int? versionId,
    String? vehicleNickName,
    String? brandName,
    String? modelName,
    String? versionName,
    int? modelYear,
    String? vehicleType,
    String? fuelCategory,
    double? tankCapacity,
    double? batteryCapacity,
    double? mileage,
    bool? active,
    bool? synced,
  }) {
    return VehicleModel(
      id: id ?? this.id,
      vehicleApiId: vehicleApiId ?? this.vehicleApiId,
      versionId: versionId ?? this.versionId,
      vehicleNickName: vehicleNickName == ''
          ? null
          : (vehicleNickName ?? this.vehicleNickName),
      brandName: brandName ?? this.brandName,
      modelName: modelName ?? this.modelName,
      versionName: versionName ?? this.versionName,
      modelYear: modelYear ?? this.modelYear,
      vehicleType: vehicleType ?? this.vehicleType,
      fuelCategory: fuelCategory ?? this.fuelCategory,
      tankCapacity: tankCapacity ?? this.tankCapacity,
      batteryCapacity: batteryCapacity ?? this.batteryCapacity,
      mileage: mileage ?? this.mileage,
      active: active ?? this.active,
      synced: synced ?? this.synced,
    );
  }

  // --- API (JSON: camelCase) ---
  factory VehicleModel.fromJson(Map<String, dynamic> json) {
    final mileage = (json['mileage'] as num?)?.toDouble() ?? 0.0;
    return VehicleModel(
      vehicleApiId: json['vehicleId'],
      versionId: json['versionId'] as int?,
      vehicleNickName: json['vehicleNickName'] as String?,
      brandName: json['brandName'] as String?,
      modelName: json['modelName'] as String?,
      versionName: json['versionName'] as String?,
      modelYear: json['modelYear'] as int?,
      vehicleType: json['vehicleType'] as String,
      fuelCategory: json['fuelCategory'] as String?,
      tankCapacity: (json['tankCapacity'] as num?)?.toDouble(),
      batteryCapacity: (json['batteryCapacity'] as num?)?.toDouble(),
      mileage: mileage,
      active: true,
      synced: true, // Se veio da API, consideramos sincronizado
    );
  }

  Map<String, dynamic> toJson() {
    return {'versionId': versionId};
  }

  // --- BANCO DE DADOS LOCAL (SQLite: snake_case) ---
  factory VehicleModel.fromMap(Map<String, dynamic> map) {
    return VehicleModel(
      id: map['id'] as int?,
      vehicleApiId: map['vehicle_api_id'] as int?,
      versionId: map['version_id'] as int?,
      brandName: map['brand_name'] as String?,
      vehicleNickName: map['vehicle_name'] as String?,
      modelName: map['model_name'] as String?,
      versionName: map['version_name'] as String?,
      modelYear: map['model_year'] as int?,
      vehicleType: map['vehicle_type'] as String,
      fuelCategory: map['fuel_category'] as String?,
      tankCapacity: (map['tank_capacity'] as num?)?.toDouble(),
      batteryCapacity: (map['battery_capacity'] as num?)?.toDouble(),
      mileage: (map['mileage'] as num).toDouble(),
      active: map['active'] == 1,
      synced: map['synced'] == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'vehicle_api_id': vehicleApiId,
      'vehicle_name': vehicleNickName,
      'version_id': versionId,
      'brand_name': brandName,
      'model_name': modelName,
      'version_name': versionName,
      'model_year': modelYear,
      'vehicle_type': vehicleType,
      'fuel_category': fuelCategory,
      'tank_capacity': tankCapacity,
      'battery_capacity': batteryCapacity,
      'mileage': mileage,
      'active': active ? 1 : 0,
      'synced': synced ? 1 : 0,
    };
  }
}
