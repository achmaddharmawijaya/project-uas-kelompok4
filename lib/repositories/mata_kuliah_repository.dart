// ============================================================================
// FILE: lib/repositories/mata_kuliah_repository.dart
// TANGGUNG JAWAB: semua operasi database (CRUD + pencarian) untuk mata kuliah.
// Lapisan ini yang "tahu" SQL; ViewModel/UI cukup memanggil method di sini.
// ============================================================================

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../database/database_helper.dart';
import '../models/mata_kuliah.dart';

class MataKuliahRepository {
  // Ambil instance database tunggal (singleton) dari DatabaseHelper.
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // READ: mengambil seluruh data mata kuliah.
  Future<List<MataKuliah>> getAll() async {
    // `await` = tunggu sampai koneksi database siap.
    final db = await _databaseHelper.database;

    // query(): SELECT * FROM mata_kuliah ORDER BY nama ASC
    // (diurutkan berdasarkan nama A-Z agar urutan daftar konsisten).
    final result = await db.query('mata_kuliah', orderBy: 'nama ASC');

    // Setiap baris (Map) diubah menjadi objek MataKuliah.
    return result.map((map) => MataKuliah.fromMap(map)).toList();
  }

  // READ: mengambil satu mata kuliah berdasarkan primary key (id).
  Future<MataKuliah?> getById(int id) async {
    final db = await _databaseHelper.database;

    // `where` + `whereArgs` = parameterized query.
    // Nilai `id` TIDAK disambung langsung ke string SQL (mencegah SQL injection),
    // melainkan dikirim terpisah lewat whereArgs dan digantikan tanda `?`.
    final result = await db.query(
      'mata_kuliah',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1, // Cukup satu baris karena id unik.
    );

    // Tidak ditemukan -> kembalikan null (bukan error).
    if (result.isEmpty) {
      return null;
    }

    return MataKuliah.fromMap(result.first);
  }

  // READ: mengambil satu mata kuliah berdasarkan KODE (kolom UNIQUE).
  // Dipakai ViewModel untuk memeriksa duplikat sebelum insert/update,
  // sehingga pesan errornya bisa jelas ("kode sudah dipakai").
  Future<MataKuliah?> getByKode(String kode) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'mata_kuliah',
      where: 'kode = ?', // Tetap parameterized -> aman dari SQL injection.
      whereArgs: [kode],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return MataKuliah.fromMap(result.first);
  }

  // CREATE: menambahkan mata kuliah baru.
  // Return value = id baris yang baru dibuat.
  Future<int> insert(MataKuliah mataKuliah) async {
    final db = await _databaseHelper.database;

    final data = mataKuliah.toMap();
    // Buang key 'id' (null), biar SQLite yang mengisi AUTOINCREMENT.
    data.remove('id');

    // ConflictAlgorithm.abort: jika ada konflik (mis. kode UNIQUE kembar),
    // operasi dibatalkan dan melempar exception -> bisa ditangani ViewModel.
    return await db.insert(
      'mata_kuliah',
      data,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  // UPDATE: memperbarui data mata kuliah yang sudah ada.
  // Return value = jumlah baris yang berubah (1 jika berhasil, 0 jika tidak ada).
  Future<int> update(MataKuliah mataKuliah) async {
    // Update tanpa id tidak masuk akal -> hentikan dengan error jelas.
    if (mataKuliah.id == null) {
      throw ArgumentError('ID mata kuliah wajib diisi untuk update.');
    }

    final db = await _databaseHelper.database;

    final data = mataKuliah.toMap();
    // 'id' tidak ikut di-update; ia hanya dipakai di WHERE.
    data.remove('id');

    return await db.update(
      'mata_kuliah',
      data, // Kolom dan nilai baru.
      where: 'id = ?',
      whereArgs: [mataKuliah.id],
    );
  }

  // DELETE: menghapus mata kuliah berdasarkan id.
  // Jika masih ada tugas yang mengacu ke id ini, database akan MENOLAK
  // (karena ON DELETE RESTRICT) dan melempar DatabaseException.
  Future<int> delete(int id) async {
    final db = await _databaseHelper.database;

    return await db.delete('mata_kuliah', where: 'id = ?', whereArgs: [id]);
  }

  // READ (pencarian): cari mata kuliah yang kode ATAU namanya mengandung keyword.
  Future<List<MataKuliah>> search(String keyword) async {
    final db = await _databaseHelper.database;

    // LIKE + wildcard `%` = "mengandung".
    // Contoh: keyword 'IF' dicocokkan dengan '%IF%' -> 'IF101', 'SIF20', dst.
    // Keyword tetap lewat whereArgs, jadi aman dari SQL injection.
    final result = await db.query(
      'mata_kuliah',
      where: 'kode LIKE ? OR nama LIKE ?',
      whereArgs: ['%$keyword%', '%$keyword%'],
      orderBy: 'nama ASC',
    );

    return result.map((map) => MataKuliah.fromMap(map)).toList();
  }
}
