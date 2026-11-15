import 'package:dio/dio.dart';

class CatalogMaintenanceCategory {
  final int id;
  final String name;

  CatalogMaintenanceCategory({required this.id, required this.name});

  factory CatalogMaintenanceCategory.fromJson(Map<String, dynamic> json) {
    return CatalogMaintenanceCategory(
      id: json['id'] as int,
      name: json['name'] as String,
    );
  }
}

class CatalogMaintenanceType {
  final int id;
  final String code;
  final String name;

  CatalogMaintenanceType({
    required this.id,
    required this.code,
    required this.name,
  });

  factory CatalogMaintenanceType.fromJson(Map<String, dynamic> json) {
    return CatalogMaintenanceType(
      id: json['id'] as int,
      code: json['code'] as String,
      name: json['name'] as String,
    );
  }
}

class CatalogMaintenanceItem {
  final int id;
  final int categoryId;
  final String categoryName;
  final String name;
  final List<CatalogMaintenanceType> allowedTypes;

  CatalogMaintenanceItem({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.name,
    required this.allowedTypes,
  });

  factory CatalogMaintenanceItem.fromJson(Map<String, dynamic> json) {
    final rawTypes = (json['allowedTypes'] as List<dynamic>?) ?? [];
    return CatalogMaintenanceItem(
      id: json['id'] as int,
      categoryId: json['categoryId'] as int,
      categoryName: json['categoryName'] as String,
      name: json['name'] as String,
      allowedTypes: rawTypes
          .map(
            (t) => CatalogMaintenanceType.fromJson(t as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}

class MaintenanceCatalogApiService {
  final Dio dio;
  MaintenanceCatalogApiService(this.dio);

  static const String _basePath = '/public/catalog/maintenance';

  List<CatalogMaintenanceCategory>? _cachedCategories;
  final Map<int, List<CatalogMaintenanceItem>> _cachedItemsByCategory = {};

  Future<List<CatalogMaintenanceCategory>> getCategories() async {
    if (_cachedCategories != null) return _cachedCategories!;
    final response = await dio.get('$_basePath/categories');
    final List<dynamic> data = response.data as List<dynamic>;
    _cachedCategories = data
        .map((json) => CatalogMaintenanceCategory.fromJson(json))
        .toList();
    return _cachedCategories!;
  }

  Future<List<CatalogMaintenanceItem>> getItemsByCategory(
    int categoryId,
  ) async {
    if (_cachedItemsByCategory.containsKey(categoryId)) {
      return _cachedItemsByCategory[categoryId]!;
    }
    final response = await dio.get(
      '$_basePath/items',
      queryParameters: {'category-id': categoryId},
    );
    final List<dynamic> data = response.data as List<dynamic>;
    final list = data
        .map((json) => CatalogMaintenanceItem.fromJson(json))
        .toList();
    _cachedItemsByCategory[categoryId] = list;
    return list;
  }

  Future<List<CatalogMaintenanceItem>> getAllItems() async {
    final categories = await getCategories();
    final lists = await Future.wait(
      categories.map((c) => getItemsByCategory(c.id)),
    );
    final all = lists.expand((e) => e).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return all;
  }

  Future<List<CatalogMaintenanceItem>> searchItems(String query) async {
    final response = await dio.get(
      '$_basePath/items/search',
      queryParameters: {'q': query},
    );
    final List<dynamic> data = response.data as List<dynamic>;
    return data.map((json) => CatalogMaintenanceItem.fromJson(json)).toList();
  }

  CatalogMaintenanceType defaultTypeFor(CatalogMaintenanceItem item) {
    if (item.allowedTypes.length == 1) {
      return item.allowedTypes.first;
    }
    return item.allowedTypes.firstWhere(
      (t) => t.code == 'TROCA',
      orElse: () => item.allowedTypes.firstWhere(
        (t) => t.code == 'INSPECAO',
        orElse: () => item.allowedTypes.first,
      ),
    );
  }
}
