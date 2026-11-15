
class VehicleDTO {
  String? name;
  final int versionId;
  final double mileage;

  VehicleDTO({this.name, required this.versionId, required this.mileage});

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'versionId': versionId,
      'mileage': mileage,
    };
  }
}
