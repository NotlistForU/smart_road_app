import 'package:smart_road_app/data/models/supply_model.dart';

class PublicSupplyModel {
  final DateTime? supplyDate;
  final double costPerKm;
  final double? kmPerLiter;
  final double? kmPerKwh;
  final double? kmPerMj;
  final double? key;
  final double? mjPerLiter;
  final double? mjPerKwh;
  final double? kilometersTraveled;
  final double? liters;
  final double? kwh;
  final String? fuelType;
  final double? totalCost;
  PublicSupplyModel({
    this.supplyDate,
    required this.costPerKm,
    this.kmPerLiter,
    this.kmPerKwh,
    this.kmPerMj,
    this.key,
    this.mjPerLiter,
    this.mjPerKwh,
    this.kilometersTraveled,
    this.liters,
    this.kwh,
    this.fuelType,
    this.totalCost,
  });
  factory PublicSupplyModel.fromJson(Map<String, dynamic> json) {
    return PublicSupplyModel(
      supplyDate: json['supplyDate'] != null
          ? DateTime.tryParse(json['supplyDate'].toString())
          : null,
      costPerKm: (json['costPerKm'] as num?)?.toDouble() ?? 0.0,
      kmPerLiter: (json['kmPerLiter'] as num?)?.toDouble(),
      kmPerKwh: (json['kmPerKwh'] as num?)?.toDouble(),
      kmPerMj: (json['kmPerMj'] as num?)?.toDouble(),
      key: (json['key'] as num?)?.toDouble(),
      mjPerLiter: (json['mjPerLiter'] as num?)?.toDouble(),
      mjPerKwh: (json['mjPerKwh'] as num?)?.toDouble(),
      kilometersTraveled: (json['kilometersTraveled'] as num?)?.toDouble(),
      liters: (json['liters'] as num?)?.toDouble(),
      kwh: (json['kwh'] as num?)?.toDouble(),
      fuelType: json['fuelType']?.toString(),
      totalCost: (json['totalCost'] as num?)?.toDouble(),
    );
  }

  SupplyModel toSupplyModel() {
    double? pricePerLiter;
    double? pricePerKwh;
    if (totalCost != null) {
      if (liters != null && liters! > 0) {
        pricePerLiter = totalCost! / liters!;
      } else if (kwh != null && kwh! > 0) {
        pricePerKwh = totalCost! / kwh!;
      }
    }
    return SupplyModel(
      vehicleId: 0,
      supplyDate: supplyDate ?? DateTime.now(),
      kilometersTraveled: kilometersTraveled ?? 0.0,
      fuelType: fuelType,
      liters: liters,
      kwh: kwh,
      pricePerLiter: pricePerLiter,
      pricePerKwh: pricePerKwh,
    );
  }
}

class PublicMaintenanceItemModel {
  final String tagName;
  final double? cost;
  final double? intervalKm;

  PublicMaintenanceItemModel({
    required this.tagName,
    this.cost,
    this.intervalKm,
  });

  factory PublicMaintenanceItemModel.fromJson(Map<String, dynamic> json) {
    return PublicMaintenanceItemModel(
      tagName: (json['tagName'] as String?) ?? '',
      cost: (json['cost'] as num?)?.toDouble(),
      intervalKm: (json['intervalKm'] as num?)?.toDouble(),
    );
  }
}

class PublicMaintenanceModel {
  final double maintenanceMileage;
  final double totalPrice;
  final bool revision;
  final List<PublicMaintenanceItemModel> items;

  double get price => totalPrice;

  PublicMaintenanceModel({
    required this.maintenanceMileage,
    required this.totalPrice,
    this.revision = false,
    this.items = const [],
  });

  factory PublicMaintenanceModel.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List<dynamic>?) ?? [];
    return PublicMaintenanceModel(
      maintenanceMileage:
          (json['maintenanceMileage'] as num?)?.toDouble() ?? 0.0,
      totalPrice: (json['totalPrice'] as num?)?.toDouble() ?? 0.0,
      revision: (json['revision'] as bool?) ?? false,
      items: rawItems
          .map(
            (e) =>
                PublicMaintenanceItemModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}
