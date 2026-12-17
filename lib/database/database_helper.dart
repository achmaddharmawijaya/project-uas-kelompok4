// ============================================================================
// FILE: lib/database/database_helper.dart
// TANGGUNG JAWAB: membuka, menyiapkan (schema), dan menutup koneksi SQLite.
// POLA: Singleton -> hanya ada SATU instance DatabaseHelper di seluruh aplikasi,
// sehingga koneksi database tidak dibuka berulang-ulang.
// ============================================================================

import 'dart:io'; // Dibutuhkan untuk Platform.isWindows/isLinux/... (deteksi OS).

import 'package:flutter/foundation.dart'; // Menyediakan kIsWeb (apakah aplikasi jalan di web?).
import 'package:path/path.dart'; // Menyediakan join() untuk menyusun path file.
import 'package:path_provider/path_provider.dart'; // Mencari folder penyimpanan aplikasi di perangkat.
// Di Android/iOS kita pakai implementasi SQLite milik plugin sqflite.
// `show` membatasi import hanya ke nama yang dibutuhkan agar tidak bentrok.
import 'package:sqflite/sqflite.dart' show databaseFactorySqflitePlugin;
import 'package:sqflite_common_ffi/sqflite_ffi.dart'; // SQLite versi FFI untuk desktop (Windows/Linux/macOS) dan test.

class DatabaseHelper {
  // Constructor privat (diawali "_"):
  // hanya bisa dipanggil dari dalam class ini, mencegah `DatabaseHelper()`
  // dibuat dari luar. Ini bagian penting dari pola singleton.
  DatabaseHelper._internal();

  // Instance tunggal yang dipakai seluruh lapisan aplikasi.
  // `static` = milik class, bukan milik objek; `final` = tidak bisa diganti.
  static final DatabaseHelper instance = DatabaseHelper._internal();

  // Tempat menyimpan (cache) koneksi database yang sudah dibuka.
  // Tanda `?` berarti boleh bernilai null (belum dibuka).
  static Database? _database;

  // Getter untuk mendapatkan objek Database siap pakai.
  // `Future` + `async` dipakai karena membuka database butuh waktu (I/O).
  Future<Database> get database async {
    // Kalau koneksi sudah ada, langsung kembalikan yang tersimpan.
    if (_database != null) {
      return _database!; // Tanda `!` = "saya yakin nilainya tidak null".
    }

    // Kalau belum ada: buka dulu, lalu simpan hasilnya ke field _database.
    _database = await _initDatabase();
    return _database!;
  }

  // Fungsi privat yang benar-benar membuka file database
  // dan menyiapkan struktur tabel di dalamnya.
  Future<Database> _initDatabase() async {
    // Aplikasi ini memakai SQLite yang tidak tersedia di web.
    // Di web, sqflite & path_provider tidak punya implementasi, jadi
    // beri pesan yang jelas alih-alih error plugin yang membingungkan.
    if (kIsWeb) {
      throw UnsupportedError(
        'Aplikasi ini menggunakan SQLite dan tidak mendukung web. '
        'Jalankan di Android atau desktop (Windows/Linux/macOS).',
      );
    }

    // Pilih "mesin" SQLite sesuai platform:
    // - Desktop (Windows/Linux/macOS): pakai FFI (SQLite native).
    // - Android/iOS: pakai plugin sqflite bawaan.
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    } else {
      databaseFactory = databaseFactorySqflitePlugin;
    }

    // Mengambil direktori penyimpanan aplikasi yang PERSISTEN.
    // Catatan: sengaja bukan direktori cache, karena cache boleh dihapus
    // sistem kapan saja dan data tugas harus tetap tersimpan.
    final direktoriAplikasi = await getApplicationSupportDirectory();

    // Membuat lokasi file database:
    // join() menggabungkan folder + nama file dengan separator yang benar
    // sesuai sistem operasi (mis. `\` di Windows, `/` di Linux/Android).
    final databasePath = join(direktoriAplikasi.path, 'pengelola_tugas.db');

    // openDatabase: membuka file database jika sudah ada,
    // atau membuat file baru jika belum ada.
    return await openDatabase(
      databasePath,
      version:
          1, // Versi schema. Naikkan angka ini + tambahkan onUpgrade jika struktur tabel berubah.
      // onConfigure dijalankan SEBELUM onCreate/onUpgrade.
      onConfigure: (db) async {
        // Foreign key di SQLite secara default NONAKTIF,
        // jadi harus dinyalakan manual setiap koneksi dibuka.
        // Dengan ini relasi tugas -> mata_kuliah benar-benar dijaga oleh database.
        await db.execute('PRAGMA foreign_keys = ON');
      },

      // onCreate hanya dijalankan SEKALI: saat file database pertama kali dibuat.
      onCreate: (db, version) async {
        // Tabel 1: mata kuliah.
        // - INTEGER PRIMARY KEY AUTOINCREMENT: id otomatis bertambah.
        // - UNIQUE: kode tidak boleh kembar.
        // - NOT NULL: wajib diisi.
        await db.execute('''
          CREATE TABLE mata_kuliah (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            kode TEXT NOT NULL UNIQUE,
            nama TEXT NOT NULL,
            dosen TEXT,
            semester INTEGER NOT NULL
          )
        ''');

        // Tabel 2: tugas, berelasi ke mata_kuliah.
        // - CHECK: status hanya boleh salah satu dari tiga nilai.
        // - FOREIGN KEY: mata_kuliah_id harus merujuk id yang ada di mata_kuliah.
        // - ON DELETE RESTRICT: mata kuliah TIDAK bisa dihapus selama masih
        //   punya tugas (mencegah data tugas "yatim"/tanpa induk).
        // - ON UPDATE CASCADE: jika id mata kuliah berubah, ikut menyesuaikan.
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

        // Index = "daftar isi" tambahan pada tabel.
        // Gunanya mempercepat query yang sering memakai kolom tersebut
        // (mirip index di buku: cari data tanpa membaca semua baris).

        // Index untuk query "tugas berdasarkan mata kuliah".
        await db.execute('''
          CREATE INDEX idx_tugas_mata_kuliah
          ON tugas(mata_kuliah_id)
        ''');

        // Index gabungan untuk query filter tenggat dan status
        // (mis. mencari tugas yang terlambat).
        await db.execute('''
          CREATE INDEX idx_tugas_tenggat_status
          ON tugas(tenggat, status)
        ''');
      },
    );
  }

  // Menutup koneksi database.
  // Biasanya dipanggil saat test selesai atau aplikasi benar-benar berhenti.
  Future<void> close() async {
    if (_database != null) {
      await _database!.close(); // Tutup koneksi ke file database.
      _database = null; // Kosongkan cache agar bisa dibuka ulang nanti.
    }
  }
}
