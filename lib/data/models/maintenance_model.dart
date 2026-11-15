class MaintenanceRecordItemModel {
  final int? id;
  final int? itemApiId;
  final int? categoryId;
  final String? categoryName;
  final int itemId;
  final String itemName;
  final int typeId;
  final String? typeCode;
  final String typeName;
  final double? cost;
  final String? description;

  MaintenanceRecordItemModel({
    this.id,
    this.itemApiId,
    this.categoryId,
    this.categoryName,
    required this.itemId,
    required this.itemName,
    required this.typeId,
    this.typeCode,
    required this.typeName,
    this.cost,
    this.description,
  });

  factory MaintenanceRecordItemModel.fromJson(Map<String, dynamic> json) {
    return MaintenanceRecordItemModel(
      itemApiId: json['id'] as int?,
      categoryId: json['categoryId'] as int?,
      categoryName: json['categoryName'] as String?,
      itemId: json['itemId'] as int,
      itemName: json['itemName'] as String,
      typeId: json['typeId'] as int,
      typeCode: json['typeCode'] as String?,
      typeName: json['typeName'] as String,
      cost: (json['cost'] as num?)?.toDouble(),
      description: json['description'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'itemId': itemId,
      'typeId': typeId,
      if (cost != null) 'cost': cost,
      if (description != null && description!.isNotEmpty)
        'description': description,
    };
  }

  factory MaintenanceRecordItemModel.fromMap(Map<String, dynamic> map) {
    return MaintenanceRecordItemModel(
      id: map['id'] as int?,
      itemApiId: map['record_item_api_id'] as int?,
      categoryId: map['category_id'] as int?,
      categoryName: map['category_name'] as String?,
      itemId: map['item_id'] as int,
      itemName: map['item_name'] as String,
      typeId: map['type_id'] as int,
      typeCode: map['type_code'] as String?,
      typeName: map['type_name'] as String,
      cost: (map['cost'] as num?)?.toDouble(),
      description: map['description'] as String?,
    );
  }

  Map<String, dynamic> toMap(int maintenanceId) {
    return {
      if (id != null) 'id': id,
      'record_item_api_id': itemApiId,
      'maintenance_id': maintenanceId,
      'category_id': categoryId,
      'category_name': categoryName,
      'item_id': itemId,
      'item_name': itemName,
      'type_id': typeId,
      'type_code': typeCode,
      'type_name': typeName,
      'cost': cost,
      'description': description,
    };
  }

  MaintenanceRecordItemModel copyWith({
    int? id,
    int? itemApiId,
    int? categoryId,
    String? categoryName,
    int? itemId,
    String? itemName,
    int? typeId,
    String? typeCode,
    String? typeName,
    double? cost,
    bool clearCost = false,
    String? description,
    bool clearDescription = false,
  }) {
    return MaintenanceRecordItemModel(
      id: id ?? this.id,
      itemApiId: itemApiId ?? this.itemApiId,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      itemId: itemId ?? this.itemId,
      itemName: itemName ?? this.itemName,
      typeId: typeId ?? this.typeId,
      typeCode: typeCode ?? this.typeCode,
      typeName: typeName ?? this.typeName,
      cost: clearCost ? null : (cost ?? this.cost),
      description: clearDescription ? null : (description ?? this.description),
    );
  }
}

class MaintenanceModel {
  final int? id;
  final int? maintenanceApiId;
  final int vehicleId;
  final DateTime maintenanceDate;
  final double maintenanceMileage;
  final String? description;
  final double totalCost;
  final bool revision;
  final List<MaintenanceRecordItemModel> items;
  final bool synced;

  double get price => totalCost;

  MaintenanceModel({
    this.id,
    this.maintenanceApiId,
    required this.vehicleId,
    required this.maintenanceDate,
    required this.maintenanceMileage,
    this.description,
    required this.totalCost,
    this.revision = false,
    this.items = const [],
    this.synced = false,
  });

  MaintenanceModel copyWith({
    int? id,
    int? maintenanceApiId,
    int? vehicleId,
    DateTime? maintenanceDate,
    double? maintenanceMileage,
    String? description,
    double? totalCost,
    bool? revision,
    List<MaintenanceRecordItemModel>? items,
    bool? synced,
  }) {
    return MaintenanceModel(
      id: id ?? this.id,
      maintenanceApiId: maintenanceApiId ?? this.maintenanceApiId,
      vehicleId: vehicleId ?? this.vehicleId,
      maintenanceDate: maintenanceDate ?? this.maintenanceDate,
      maintenanceMileage: maintenanceMileage ?? this.maintenanceMileage,
      description: description ?? this.description,
      totalCost: totalCost ?? this.totalCost,
      revision: revision ?? this.revision,
      items: items ?? this.items,
      synced: synced ?? this.synced,
    );
  }

  // --- API REST (JSON: camelCase) ---
  factory MaintenanceModel.fromJson(
    Map<String, dynamic> json, {
    required int localVehicleId,
  }) {
    final rawItems = (json['items'] as List<dynamic>?) ?? [];
    return MaintenanceModel(
      maintenanceApiId: json['id'] as int?,
      vehicleId: localVehicleId,
      maintenanceDate: DateTime.parse(json['maintenanceDate'] as String),
      maintenanceMileage: (json['maintenanceMileage'] as num).toDouble(),
      description: json['description'] as String?,
      totalCost: (json['totalCost'] as num).toDouble(),
      revision: (json['revision'] as bool?) ?? false,
      items: rawItems
          .map(
            (e) =>
                MaintenanceRecordItemModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      synced: true,
    );
  }

  Map<String, dynamic> toJson({required int vehicleApiId}) {
    return {
      if (maintenanceApiId != null) 'id': maintenanceApiId,
      'vehicleId': vehicleApiId,
      'maintenanceDate': maintenanceDate
          .toLocal()
          .toIso8601String()
          .split('.')
          .first,
      'maintenanceMileage': maintenanceMileage,
      if (description != null && description!.isNotEmpty)
        'description': description,
      'totalCost': totalCost,
      'revision': revision,
      'items': items.map((i) => i.toJson()).toList(),
    };
  }

  // --- BANCO LOCAL SQLITE (snake_case) ---
  factory MaintenanceModel.fromMap(
    Map<String, dynamic> map, {
    List<MaintenanceRecordItemModel> items = const [],
  }) {
    return MaintenanceModel(
      id: map['id'] as int?,
      maintenanceApiId: map['maintenance_api_id'] as int?,
      vehicleId: map['vehicle_id'] as int,
      maintenanceDate: DateTime.parse(map['maintenance_date'] as String),
      maintenanceMileage: (map['maintenance_mileage'] as num).toDouble(),
      description: map['description'] as String?,
      totalCost: (map['total_cost'] as num).toDouble(),
      revision: map['revision'] == 1,
      items: items,
      synced: map['synced'] == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'maintenance_api_id': maintenanceApiId,
      'vehicle_id': vehicleId,
      'maintenance_date': maintenanceDate.toIso8601String(),
      'maintenance_mileage': maintenanceMileage,
      'description': description,
      'total_cost': totalCost,
      'revision': revision ? 1 : 0,
      'synced': synced ? 1 : 0,
    };
  }
}

enum MaintenanceScheduleStatus {
  pending('PENDING'),
  completed('COMPLETED'),
  cancelled('CANCELLED');

  final String value;
  const MaintenanceScheduleStatus(this.value);

  static MaintenanceScheduleStatus fromString(String? raw) {
    switch (raw?.toUpperCase()) {
      case 'COMPLETED':
        return MaintenanceScheduleStatus.completed;
      case 'CANCELLED':
        return MaintenanceScheduleStatus.cancelled;
      case 'PENDING':
      default:
        return MaintenanceScheduleStatus.pending;
    }
  }
}

class MaintenanceScheduleModel {
  final int? id;
  final int? scheduleApiId;
  final int vehicleId;
  final int? maintenanceId;
  final int? maintenanceRecordApiId;
  final DateTime? scheduledDate;
  final double? scheduledOdometer;
  final double? estimatedCost;
  final MaintenanceScheduleStatus status;
  final bool synced;

  MaintenanceScheduleModel({
    this.id,
    this.scheduleApiId,
    required this.vehicleId,
    this.maintenanceId,
    this.maintenanceRecordApiId,
    this.scheduledDate,
    this.scheduledOdometer,
    this.estimatedCost,
    this.status = MaintenanceScheduleStatus.pending,
    this.synced = false,
  });

  MaintenanceScheduleModel copyWith({
    int? id,
    int? scheduleApiId,
    int? vehicleId,
    int? maintenanceId,
    bool clearMaintenanceId = false,
    int? maintenanceRecordApiId,
    bool clearMaintenanceRecordApiId = false,
    DateTime? scheduledDate,
    bool clearScheduledDate = false,
    double? scheduledOdometer,
    bool clearScheduledOdometer = false,
    double? estimatedCost,
    bool clearEstimatedCost = false,
    MaintenanceScheduleStatus? status,
    bool? synced,
  }) {
    return MaintenanceScheduleModel(
      id: id ?? this.id,
      scheduleApiId: scheduleApiId ?? this.scheduleApiId,
      vehicleId: vehicleId ?? this.vehicleId,
      maintenanceId: clearMaintenanceId
          ? null
          : (maintenanceId ?? this.maintenanceId),
      maintenanceRecordApiId: clearMaintenanceRecordApiId
          ? null
          : (maintenanceRecordApiId ?? this.maintenanceRecordApiId),
      scheduledDate: clearScheduledDate
          ? null
          : (scheduledDate ?? this.scheduledDate),
      scheduledOdometer: clearScheduledOdometer
          ? null
          : (scheduledOdometer ?? this.scheduledOdometer),
      estimatedCost: clearEstimatedCost
          ? null
          : (estimatedCost ?? this.estimatedCost),
      status: status ?? this.status,
      synced: synced ?? this.synced,
    );
  }

  factory MaintenanceScheduleModel.fromJson(
    Map<String, dynamic> json, {
    required int localVehicleId,
    int? localMaintenanceId,
  }) {
    return MaintenanceScheduleModel(
      scheduleApiId: json['id'] as int?,
      vehicleId: localVehicleId,
      maintenanceId: localMaintenanceId,
      maintenanceRecordApiId: json['maintenanceRecordId'] as int?,
      scheduledDate: json['scheduledDate'] != null
          ? DateTime.parse(json['scheduledDate'] as String)
          : null,
      scheduledOdometer: (json['scheduledOdometer'] as num?)?.toDouble(),
      estimatedCost: (json['estimatedCost'] as num?)?.toDouble(),
      status: MaintenanceScheduleStatus.fromString(json['status'] as String?),
      synced: true,
    );
  }

  Map<String, dynamic> toJson({required int vehicleApiId}) {
    return {
      if (scheduleApiId != null) 'id': scheduleApiId,
      'vehicleId': vehicleApiId,
      if (maintenanceRecordApiId != null)
        'maintenanceRecordId': maintenanceRecordApiId,
      if (scheduledDate != null)
        'scheduledDate': scheduledDate!
            .toLocal()
            .toIso8601String()
            .split('.')
            .first,
      if (scheduledOdometer != null) 'scheduledOdometer': scheduledOdometer,
      if (estimatedCost != null) 'estimatedCost': estimatedCost,
      'status': status.value,
    };
  }

  factory MaintenanceScheduleModel.fromMap(Map<String, dynamic> map) {
    return MaintenanceScheduleModel(
      id: map['id'] as int?,
      scheduleApiId: map['schedule_api_id'] as int?,
      vehicleId: map['vehicle_id'] as int,
      maintenanceId: map['maintenance_id'] as int?,
      maintenanceRecordApiId: map['maintenance_record_api_id'] as int?,
      scheduledDate: map['scheduled_date'] != null
          ? DateTime.parse(map['scheduled_date'] as String)
          : null,
      scheduledOdometer: (map['scheduled_odometer'] as num?)?.toDouble(),
      estimatedCost: (map['estimated_cost'] as num?)?.toDouble(),
      status: MaintenanceScheduleStatus.fromString(map['status'] as String?),
      synced: map['synced'] == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'schedule_api_id': scheduleApiId,
      'vehicle_id': vehicleId,
      'maintenance_id': maintenanceId,
      'maintenance_record_api_id': maintenanceRecordApiId,
      'scheduled_date': scheduledDate?.toIso8601String(),
      'scheduled_odometer': scheduledOdometer,
      'estimated_cost': estimatedCost,
      'status': status.value,
      'synced': synced ? 1 : 0,
    };
  }
}
