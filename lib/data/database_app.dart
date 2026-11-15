import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseApp {
  static final DatabaseApp instance = DatabaseApp._init();
  static Database? _database;

  DatabaseApp._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('smart_road.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 9,
      onConfigure: (db) async => await db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _createDB,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          try {
            await db.execute(
              'ALTER TABLE vehicles ADD COLUMN tank_capacity REAL',
            );
          } catch (_) {}
          try {
            await db.execute(
              'ALTER TABLE vehicles ADD COLUMN battery_capacity REAL',
            );
          } catch (_) {}
        }
        if (oldVersion < 3) {
          try {
            await db.execute(
              'ALTER TABLE vehicles ADD COLUMN vehicle_name TEXT',
            );
          } catch (_) {}
        }
        if (oldVersion < 4) {
          try {
            await db.execute('ALTER TABLE supplies ADD COLUMN fuel_type TEXT');
          } catch (_) {}

          try {
            const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
            const textType = 'TEXT';
            const boolType = 'INTEGER';
            const integerType = 'INTEGER';
            const realType = 'REAL';
            await db.execute('''
              CREATE TABLE IF NOT EXISTS maintenances (
                id $idType,
                maintenance_api_id $integerType,
                vehicle_id $integerType NOT NULL,
                maintenance_date $textType NOT NULL,
                maintenance_mileage $realType NOT NULL,
                description $textType NOT NULL,
                price $realType NOT NULL,
                synced $boolType NOT NULL DEFAULT 0,
                FOREIGN KEY (vehicle_id) REFERENCES vehicles (id) ON DELETE CASCADE
              )
              ''');
          } catch (_) {}
        }
        if (oldVersion < 5) {
          try {
            await db.execute(
              'ALTER TABLE vehicles ADD COLUMN fuel_category TEXT',
            );
          } catch (_) {}
        }
        // if (oldVersion < 6) { NOT USE ANYMORE! but I decide to keep for memory
        //   try {
        //     await db.execute('ALTER TABLE maintenances ADD COLUMN tag TEXT');
        //   } catch (_) {}
        // }
        if (oldVersion < 7) {
          try {
            await db.execute('''
              CREATE TABLE IF NOT EXISTS maintenance_tags (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                tag_api_id INTEGER,
                name TEXT NOT NULL UNIQUE
              )
            ''');
          } catch (_) {}
          try {
            await db.execute(
              'ALTER TABLE maintenances ADD COLUMN tag_id INTEGER REFERENCES maintenance_tags (id)',
            );
          } catch (_) {}
        }

        if (oldVersion < 8) {
          await db.execute('DROP TABLE IF EXISTS maintenance_record_items');
          await db.execute('DROP TABLE IF EXISTS maintenances');
          await db.execute('DROP TABLE IF EXISTS maintenance_tags');
          await _createMaintenanceTables(db);
        }

        if (oldVersion < 9) {
          await _createMaintenanceScheduleTable(db);
        }
      },
    );
  }

  Future _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT';
    const boolType = 'INTEGER';
    const integerType = 'INTEGER';
    const realType = 'REAL';

    // Tabela de Veículos
    await db.execute('''
      CREATE TABLE vehicles (
        id $idType,
        vehicle_api_id $integerType,
        version_id $integerType,
        vehicle_name $textType,
        brand_name $textType,
        model_name $textType,
        version_name $textType,
        model_year $integerType,
        vehicle_type $textType,
        fuel_category $textType,
        tank_capacity $realType,
        battery_capacity $realType,
        mileage $realType NOT NULL,
        active $boolType NOT NULL,
        synced $boolType NOT NULL
      )
    ''');

    // Tabela de Abastecimentos
    await db.execute('''
      CREATE TABLE supplies (
        id $idType,
        supply_api_id $integerType,
        vehicle_id $integerType NOT NULL,
        supply_date $textType NOT NULL,
        kilometers_traveled $realType NOT NULL,
        fuel_type $textType,
        liters $realType,
        kwh $realType,
        price_per_liter $realType,
        price_per_kwh $realType,
        synced $boolType NOT NULL DEFAULT 0,
        FOREIGN KEY (vehicle_id) REFERENCES vehicles (id) ON DELETE CASCADE
      )
    ''');

    await _createMaintenanceTables(db);

    await _createMaintenanceScheduleTable(db);

    await db.execute('''
      CREATE TABLE users (
        id $idType,
        api_id $integerType,
        name $textType,
        email $textType
      )
      ''');
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }

  Future<void> _createMaintenanceTables(Database db) async {
    await db.execute('''
      CREATE TABLE maintenances (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        maintenance_api_id INTEGER,
        vehicle_id INTEGER NOT NULL,
        maintenance_date TEXT NOT NULL,
        maintenance_mileage REAL NOT NULL,
        description TEXT,
        total_cost REAL NOT NULL,
        revision INTEGER NOT NULL DEFAULT 0,
        synced INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (vehicle_id) REFERENCES vehicles (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE maintenance_record_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        record_item_api_id INTEGER,
        maintenance_id INTEGER NOT NULL,
        category_id INTEGER,
        category_name TEXT,
        item_id INTEGER NOT NULL,
        item_name TEXT NOT NULL,
        type_id INTEGER NOT NULL,
        type_code TEXT,
        type_name TEXT NOT NULL,
        cost REAL,
        description TEXT,
        FOREIGN KEY (maintenance_id) REFERENCES maintenances (id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _createMaintenanceScheduleTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS maintenance_schedules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        schedule_api_id INTEGER,
        vehicle_id INTEGER NOT NULL,
        maintenance_id INTEGER,
        maintenance_record_api_id INTEGER,
        scheduled_date TEXT,
        scheduled_odometer REAL,
        estimated_cost REAL,
        status TEXT NOT NULL DEFAULT 'PENDING',
        synced INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (vehicle_id) REFERENCES vehicles (id) ON DELETE CASCADE,
        FOREIGN KEY (maintenance_id) REFERENCES maintenances (id) ON DELETE SET NULL
      )
    ''');
  }
}
