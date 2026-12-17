
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../database/database_helper.dart';
import '../models/tugas.dart';

class TugasRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // Mengambil seluruh tugas beserta nama mata kuliah.
  Future<List<Tugas>> getAll() async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'tugas',
      orderBy: 'tenggat ASC',
    );

    return result.map((map) => Tugas.fromMap(map)).toList();
  }

  // Mengambil tugas berdasarkan ID.
  Future<Tugas?> getById(int id) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'tugas',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return Tugas.fromMap(result.first);
  }

  // Menambahkan tugas.
  Future<int> insert(Tugas tugas) async {
    final db = await _databaseHelper.database;

    final data = tugas.toMap();
    data.remove('id');

    return await db.insert(
      'tugas',
      data,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  // Memperbarui tugas.
  Future<int> update(Tugas tugas) async {
    if (tugas.id == null) {
      throw ArgumentError('ID tugas wajib diisi untuk update.');
    }

    final db = await _databaseHelper.database;

    final data = tugas.toMap();
    data.remove('id');

    return await db.update(
      'tugas',
      data,
      where: 'id = ?',
      whereArgs: [tugas.id],
    );
  }

  // Mengubah status pengerjaan tugas.
  Future<int> updateStatus(int id, String status) async {
    const statusValid = [
      'belum_dikerjakan',
      'dikerjakan',
      'selesai',
    ];

    if (!statusValid.contains(status)) {
      throw ArgumentError('Status tugas tidak valid.');
    }

    final db = await _databaseHelper.database;

    return await db.update(
      'tugas',
      {
        'status': status,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Menghapus tugas.
  Future<int> delete(int id) async {
    final db = await _databaseHelper.database;

    return await db.delete(
      'tugas',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Mencari tugas berdasarkan judul.
  Future<List<Tugas>> search(String keyword) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'tugas',
      where: 'judul LIKE ?',
      whereArgs: ['%$keyword%'],
      orderBy: 'tenggat ASC',
    );

    return result.map((map) => Tugas.fromMap(map)).toList();
  }

  // Memfilter tugas berdasarkan mata kuliah.
  Future<List<Tugas>> getByMataKuliah(int mataKuliahId) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'tugas',
      where: 'mata_kuliah_id = ?',
      whereArgs: [mataKuliahId],
      orderBy: 'tenggat ASC',
    );

    return result.map((map) => Tugas.fromMap(map)).toList();
  }

  // Mengambil tugas yang sudah terlambat dan belum selesai.
  Future<List<Tugas>> getTerlambat() async {
    final db = await _databaseHelper.database;

    final hariIni = DateTime.now();
    final tanggalHariIni =
        '${hariIni.year.toString().padLeft(4, '0')}-'
        '${hariIni.month.toString().padLeft(2, '0')}-'
        '${hariIni.day.toString().padLeft(2, '0')}';

    final result = await db.query(
      'tugas',
      where: "tenggat < ? AND status != 'selesai'",
      whereArgs: [tanggalHariIni],
      orderBy: 'tenggat ASC',
    );

    return result.map((map) => Tugas.fromMap(map)).toList();
  }
}
