import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DatabaseHelper {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();
    return _database!;
  } 

  Future<Database> _initDatabase() async {
    // Inisialisasi SQLite FFI khusus Windows Desktop.
    if (!kIsWeb && Platform.isWindows) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    // Mengambil direktori penyimpanan aplikasi.
    final Directory = await getApplicationCacheDirectory();

    // Membuat lokasi file database.
    final databasePath = join(
      Directory.path,
      'pengelola_tugas.db',
    );

    return await openDatabase(
      databasePath,
      version: 1,

      // Mengaktifkan foreign key.
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },

      // Membuat tabel ketika database pertama kali dibuat.
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE mata_kuliah (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            kode TEXT NOT NULL UNIQUE,
            nama TEXT NOT NULL,
            dosen TEXT,
            semester INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE tugas (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            mata_kuliah_id INTEGER NOT NULL,
            judul TEXT NOT NULL,
            deskripsi TEXT,
            tenggat TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'belum_dikerjakan'
              CHECK (
                status IN (
                  'belum_dikerjakan',
                  'dikerjakan',
                  'selesai'
                )
              ),
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,

            FOREIGN KEY (mata_kuliah_id)
              REFERENCES mata_kuliah(id)
              ON UPDATE CASCADE
              ON DELETE RESTRICT
          )
        ''');

        // Index untuk mempercepat pencarian tugas.
        await db.execute('''
          CREATE INDEX idx_tugas_mata_kuliah
          ON tugas(mata_kuliah_id)
        ''');

        await db.execute('''
          CREATE INDEX idx_tugas_tenggat_status
          ON tugas(tenggat, status)
        ''');
      },
    );
  }

  // Menutup koneksi database.
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}