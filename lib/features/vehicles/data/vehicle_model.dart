import 'package:equatable/equatable.dart';

class VehicleModel extends Equatable {
  final int? id;
  // final int brandId;
  final String? brandName;
  final String model;
  final String version;
  final String licensePlate;
  final int manufactureYear;
  final double purchasePrice;
  final int currentMileage;
  final double fuelTankCapacity;
  final bool active;
  const VehicleModel({
    this.id,
    // required this.brandId,
    this.brandName,
    required this.model,
    required this.version,
    required this.licensePlate,
    required this.manufactureYear,
    required this.purchasePrice,
    required this.currentMileage,
    required this.fuelTankCapacity,
    this.active = true,
  });

  factory VehicleModel.fromJson(Map<String, dynamic> json) {
    return VehicleModel(
      id: json['id'],
      // brandId:
      //     json['brandId'] ??
      //     1, // Vamos fixar temporariamente na marca 1 até a integração FIPE (Fase 4)
      brandName: json['brandName'] ?? 'Desconhecida',
      model: json['model'] ?? '',
      version: json['version'] ?? '',
      licensePlate: json['licensePlate'] ?? '',
      manufactureYear: json['manufactureYear'] ?? 2000,
      purchasePrice: (json['purchasePrice'] ?? 0).toDouble(),
      currentMileage: json['currentMileage'] ?? 0,
      fuelTankCapacity: (json['fuelTankCapacity'] ?? 0).toDouble(),
      active: json['active'] ?? true,
    );
  }

  // Sends to Spring Boot (RequestDTO)
  Map<String, dynamic> toJson() {
    return {
      // 'brandId': brandId, // Fixado até a fase 4
      'brandName': brandName,
      'model': model,
      'version': version,
      'licensePlate': licensePlate,
      'manufactureYear': manufactureYear,
      'purchasePrice': purchasePrice,
      'currentMileage': currentMileage,
      'fuelTankCapacity': fuelTankCapacity,
      'vehicleType':
          'CAR', // Discriminator required by the API (Single Table Inheritance)
    };
  }

  @override
  List<Object?> get props => [
    id,
    // brandId,
    brandName,
    model,
    version,
    licensePlate,
    manufactureYear,
    purchasePrice,
    currentMileage,
    fuelTankCapacity,
    active,
  ];
}
