import 'package:dio/dio.dart';
import 'package:smart_road_app/data/models/pubblic_dashboard_model.dart';

class PublicDashboardService {
  final Dio dio;
  PublicDashboardService(this.dio);

  Future<
    ({
      List<PublicSupplyModel> supplies,
      List<PublicMaintenanceModel> maintenances,
    })
  >
  getPublicDashboardByVersion({
    required int versionId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    String formatIso(DateTime dt) => dt.toIso8601String().split('.').first;
    final response = await dio.post(
      '/public/get-dashboard',
      data: {
        'versionId': versionId,
        'startDate': formatIso(startDate),
        'endDate': formatIso(endDate),
      },
    );
    final List<dynamic> suppliesList =
        (response.data['supplies'] as List<dynamic>?) ?? [];
    final List<dynamic> maintenancesList =
        (response.data['maintenances'] as List<dynamic>?) ?? [];

    return (
      supplies: suppliesList
          .map((json) => PublicSupplyModel.fromJson(json))
          .toList(),
      maintenances: maintenancesList
          .map((json) => PublicMaintenanceModel.fromJson(json))
          .toList(),
    );
  }
}
