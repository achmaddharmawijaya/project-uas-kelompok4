
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../database/database_helper.dart';
import '../models/mata_kuliah.dart';

class MataKuliahRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // Mengambil seluruh data mata kuliah.
  Future<List<MataKuliah>> getAll() async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'mata_kuliah',
      orderBy: 'nama ASC',
    );

    return result.map((map) => MataKuliah.fromMap(map)).toList();
  }

  // Mengambil satu mata kuliah berdasarkan ID.
  Future<MataKuliah?> getById(int id) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'mata_kuliah',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return MataKuliah.fromMap(result.first);
  }

  // Menambahkan mata kuliah.
  Future<int> insert(MataKuliah mataKuliah) async {
    final db = await _databaseHelper.database;

    final data = mataKuliah.toMap();
    data.remove('id');

    return await db.insert(
      'mata_kuliah',
      data,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  // Memperbarui mata kuliah.
  Future<int> update(MataKuliah mataKuliah) async {
    if (mataKuliah.id == null) {
      throw ArgumentError('ID mata kuliah wajib diisi untuk update.');
    }

    final db = await _databaseHelper.database;

    final data = mataKuliah.toMap();
    data.remove('id');

    return await db.update(
      'mata_kuliah',
      data,
      where: 'id = ?',
      whereArgs: [mataKuliah.id],
    );
  }

  // Menghapus mata kuliah.
  Future<int> delete(int id) async {
    final db = await _databaseHelper.database;

    return await db.delete(
      'mata_kuliah',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Mencari mata kuliah berdasarkan kode atau nama.
  Future<List<MataKuliah>> search(String keyword) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'mata_kuliah',
      where: 'kode LIKE ? OR nama LIKE ?',
      whereArgs: ['%$keyword%', '%$keyword%'],
      orderBy: 'nama ASC',
    );

    return result.map((map) => MataKuliah.fromMap(map)).toList();
  }
}
