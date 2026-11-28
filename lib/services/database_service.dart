import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../models/subscriber.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._internal();
  static Database? _database;

  DatabaseService._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'o2_gym.db');

    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE subscribers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fullName TEXT NOT NULL,
        phone TEXT NOT NULL,
        email TEXT,
        notes TEXT,
        photoPath TEXT,
        planName TEXT NOT NULL,
        price REAL NOT NULL,
        startDate TEXT NOT NULL,
        expiryDate TEXT NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');

    await _seedSampleData(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE subscribers ADD COLUMN photoPath TEXT');
    }
  }

  /// Copies picked image into permanent app documents directory so it persists across restarts.
  Future<String> saveSubscriberPhoto(String tempFilePath) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final photosDir = Directory(p.join(docsDir.path, 'subscriber_photos'));
    if (!await photosDir.exists()) {
      await photosDir.create(recursive: true);
    }
    final ext = p.extension(tempFilePath).isNotEmpty ? p.extension(tempFilePath) : '.jpg';
    final fileName = 'sub_${DateTime.now().millisecondsSinceEpoch}$ext';
    final savedFile = await File(tempFilePath).copy(p.join(photosDir.path, fileName));
    return savedFile.path;
  }

  Future<void> _seedSampleData(Database db) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final samples = [
      Subscriber(
        fullName: 'علي حسن الموسوي',
        phone: '07701234567',
        email: 'ali.mousawi@example.com',
        notes: 'تدريب قوة وكمال أجسام - جدول 4 أيام',
        planName: 'اشتراك شهري (30 يوم)',
        price: 50000,
        startDate: today.subtract(const Duration(days: 10)),
        expiryDate: today.add(const Duration(days: 20)),
      ),
      Subscriber(
        fullName: 'مصطفى كاظم الزيدي',
        phone: '07812345678',
        email: 'mustafa.zaidi@example.com',
        notes: 'هدف إنقاص الوزن واللياقة البدنية',
        planName: 'اشتراك ربع سنوي (90 يوم)',
        price: 130000,
        startDate: today.subtract(const Duration(days: 120)),
        expiryDate: today.subtract(const Duration(days: 30)),
      ),
      Subscriber(
        fullName: 'زيد طارق الربيعي',
        phone: '07509876543',
        email: null,
        notes: 'مشترك VIP - خزانة خاصة',
        planName: 'اشتراك سنوي (365 يوم)',
        price: 450000,
        startDate: today.subtract(const Duration(days: 370)),
        expiryDate: today.subtract(const Duration(days: 5)),
      ),
    ];

    for (final sub in samples) {
      await db.insert('subscribers', sub.toMap()..remove('id'));
    }
  }

  Future<List<Subscriber>> getAllSubscribers() async {
    final db = await database;
    final maps = await db.query('subscribers', orderBy: 'expiryDate ASC');
    return maps.map((m) => Subscriber.fromMap(m)).toList();
  }

  Future<List<Subscriber>> getExpiredSubscribers() async {
    final all = await getAllSubscribers();
    return all.where((s) => s.isExpired).toList();
  }

  Future<int> insertSubscriber(Subscriber subscriber) async {
    final db = await database;
    final data = subscriber.toMap()..remove('id');
    return await db.insert('subscribers', data);
  }

  Future<int> updateSubscriber(Subscriber subscriber) async {
    final db = await database;
    return await db.update(
      'subscribers',
      subscriber.toMap(),
      where: 'id = ?',
      whereArgs: [subscriber.id],
    );
  }

  Future<int> deleteSubscriber(int id) async {
    final db = await database;
    return await db.delete(
      'subscribers',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<Subscriber> renewSubscriber(
    Subscriber subscriber, {
    required int durationDays,
    required String planName,
    required double price,
  }) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final currentExp = DateTime(
      subscriber.expiryDate.year,
      subscriber.expiryDate.month,
      subscriber.expiryDate.day,
    );

    final newStart = currentExp.isBefore(today) ? today : currentExp;
    final newExpiry = newStart.add(Duration(days: durationDays));

    final updated = subscriber.copyWith(
      planName: planName,
      price: price,
      startDate: newStart,
      expiryDate: newExpiry,
    );

    await updateSubscriber(updated);
    return updated;
  }

  Future<String> exportToJson() async {
    final subs = await getAllSubscribers();
    final payload = {
      'app': 'O2-GYM',
      'exportedAt': DateTime.now().toIso8601String(),
      'count': subs.length,
      'subscribers': subs.map((s) => s.toMap()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<int> importFromJson(String jsonString) async {
    final decoded = jsonDecode(jsonString);
    List<dynamic> items = [];
    if (decoded is Map<String, dynamic> && decoded['subscribers'] is List) {
      items = decoded['subscribers'] as List<dynamic>;
    } else if (decoded is List) {
      items = decoded;
    } else {
      throw const FormatException('صيغة ملف النسخة الاحتياطية غير صالحة');
    }

    int importedCount = 0;
    for (final item in items) {
      if (item is Map<String, dynamic>) {
        final sub = Subscriber(
          fullName: (item['fullName'] ?? '').toString().trim(),
          phone: (item['phone'] ?? '').toString().trim(),
          email: item['email']?.toString(),
          notes: item['notes']?.toString(),
          photoPath: item['photoPath']?.toString(),
          planName: (item['planName'] ?? 'اشتراك شهري (30 يوم)').toString(),
          price: (item['price'] is num) ? (item['price'] as num).toDouble() : 0.0,
          startDate: DateTime.tryParse(item['startDate']?.toString() ?? '') ?? DateTime.now(),
          expiryDate: DateTime.tryParse(item['expiryDate']?.toString() ?? '') ??
              DateTime.now().add(const Duration(days: 30)),
        );
        if (sub.fullName.isNotEmpty && sub.phone.isNotEmpty) {
          await insertSubscriber(sub);
          importedCount++;
        }
      }
    }
    return importedCount;
  }
}
