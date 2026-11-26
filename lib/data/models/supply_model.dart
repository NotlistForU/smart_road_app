class SupplyModel {
  final int? id;
  final int? supplyApiId;
  final int vehicleId;
  final DateTime supplyDate;
  final double kilometersTraveled;
  final String? fuelType; // 'GASOLINE', 'ETHANOL', 'DIESEL'
  final double? liters;
  final double? kwh;
  final double? pricePerLiter;
  final double? pricePerKwh;
  final bool synced;

  SupplyModel({
    this.id,
    this.supplyApiId,
    required this.vehicleId,
    required this.supplyDate,
    required this.kilometersTraveled,
    this.fuelType,
    this.liters,
    this.kwh,
    this.pricePerLiter,
    this.pricePerKwh,
    this.synced = false,
  });

  double get totalCost {
    final fuelCost = (liters ?? 0.0) * (pricePerLiter ?? 0.0);
    final electricCost = (kwh ?? 0.0) * (pricePerKwh ?? 0.0);
    return fuelCost + electricCost;
  }

  double get costPerKm {
    if (kilometersTraveled <= 0) return 0.0;
    return totalCost / kilometersTraveled;
  }

  // === Constantes Energéticas (MJ) ===
  static const double mjGasoline = 28.99;
  static const double mjEthanol = 20.09;
  static const double mjDiesel = 35.65;
  static const double mjPerKwh = 3.6;

  // Retorna a densidade energética correspondente ao combustível abastecido
  double get currentMjPerLiter {
    switch (fuelType) {
      case 'ETHANOL':
        return mjEthanol;
      case 'DIESEL':
        return mjDiesel;
      case 'GASOLINE':
      default:
        return mjGasoline;
    }
  }

  double? get kmPerLiter {
    if (kilometersTraveled <= 0 || liters == null || liters! <= 0) return null;
    return kilometersTraveled / liters!;
  }

  double? get kmPerKwh {
    if (kilometersTraveled <= 0 || kwh == null || kwh! <= 0) return null;
    return kilometersTraveled / kwh!;
  }

  double? get totalMj {
    final mjL = (liters != null && liters! > 0)
        ? liters! * currentMjPerLiter
        : 0.0;
    final mjE = (kwh != null && kwh! > 0) ? kwh! * mjPerKwh : 0.0;
    final total = mjL + mjE;
    return total > 0 ? total : null;
  }

  double? get kmPerMj {
    final mj = totalMj;
    if (kilometersTraveled <= 0 || mj == null) return null;
    return kilometersTraveled / mj;
  }

  double? get mjPerKm {
    final mj = totalMj;
    if (kilometersTraveled <= 0 || mj == null) return null;
    return mj / kilometersTraveled;
  }

  double? get hybridKey {
    final mj = totalMj;
    if (mj == null || mj <= 0) return null;
    final mjL = (liters != null && liters! > 0)
        ? liters! * currentMjPerLiter
        : 0.0;
    return mjL / mj;
  }

  String? get fuelTypeString {
    switch (fuelType) {
      case 'GASOLINE':
        return 'GASOLINA';
      case 'ETHANOL':
        return 'ETANOL';
      case 'DIESEL':
        return 'DIESEL';
    }
    return null;
  }

  SupplyModel copyWith({
    int? id,
    int? supplyApiId,
    int? vehicleId,
    DateTime? supplyDate,
    double? kilometersTraveled,
    String? fuelType,
    double? liters,
    double? kwh,
    double? pricePerLiter,
    double? pricePerKwh,
    bool? synced,
  }) {
    return SupplyModel(
      id: id ?? this.id,
      supplyApiId: supplyApiId ?? this.supplyApiId,
      vehicleId: vehicleId ?? this.vehicleId,
      supplyDate: supplyDate ?? this.supplyDate,
      kilometersTraveled: kilometersTraveled ?? this.kilometersTraveled,
      fuelType: fuelType ?? this.fuelType,
      liters: liters ?? this.liters,
      kwh: kwh ?? this.kwh,
      pricePerLiter: pricePerLiter ?? this.pricePerLiter,
      pricePerKwh: pricePerKwh ?? this.pricePerKwh,
      synced: synced ?? this.synced,
    );
  }

  // --- API (JSON: camelCase) ---
  factory SupplyModel.fromJson(
    Map<String, dynamic> json, {
    required int localVehicleId,
  }) {
    return SupplyModel(
      supplyApiId: json['id'] as int?,
      vehicleId: localVehicleId,
      supplyDate: DateTime.parse(json['supplyDate'] as String),
      kilometersTraveled: (json['kilometersTraveled'] as num).toDouble(),
      fuelType: json['fuelType'] as String?,
      liters: (json['liters'] as num?)?.toDouble(),
      kwh: (json['kwh'] as num?)?.toDouble(),
      pricePerLiter: (json['pricePerLiter'] as num?)?.toDouble(),
      pricePerKwh: (json['pricePerKwh'] as num?)?.toDouble(),
      synced: true,
    );
  }

  Map<String, dynamic> toJson({required int vehicleApiId}) {
    return {
      if (supplyApiId != null) 'id': supplyApiId,
      'vehicleId': vehicleApiId,
      'supplyDate': supplyDate.toLocal().toIso8601String().split('.').first,
      'kilometersTraveled': kilometersTraveled,
      if (fuelType != null) 'fuelType': fuelType,
      'liters': liters,
      'kwh': kwh,
      'pricePerLiter': pricePerLiter,
      'pricePerKwh': pricePerKwh,
    };
  }

  // --- BANCO DE DADOS LOCAL (SQLite: snake_case) ---
  factory SupplyModel.fromMap(Map<String, dynamic> map) {
    return SupplyModel(
      id: map['id'] as int?,
      supplyApiId: map['supply_api_id'] as int?,
      vehicleId: map['vehicle_id'] as int,
      supplyDate: DateTime.parse(map['supply_date'] as String),
      kilometersTraveled: (map['kilometers_traveled'] as num).toDouble(),
      fuelType: map['fuel_type'] as String?,
      liters: (map['liters'] as num?)?.toDouble(),
      kwh: (map['kwh'] as num?)?.toDouble(),
      pricePerLiter: (map['price_per_liter'] as num?)?.toDouble(),
      pricePerKwh: (map['price_per_kwh'] as num?)?.toDouble(),
      synced: map['synced'] == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'supply_api_id': supplyApiId,
      'vehicle_id': vehicleId,
      'supply_date': supplyDate.toIso8601String(),
      'kilometers_traveled': kilometersTraveled,
      'fuel_type': fuelType,
      'liters': liters,
      'kwh': kwh,
      'price_per_liter': pricePerLiter,
      'price_per_kwh': pricePerKwh,
      'synced': synced ? 1 : 0,
    };
  }
}
