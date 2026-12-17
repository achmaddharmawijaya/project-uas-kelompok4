// ============================================================================
// FILE: lib/repositories/tugas_repository.dart
// TANGGUNG JAWAB: semua operasi database (CRUD, pencarian, filter, ringkasan)
// untuk tugas. Semua query SQL tugas ada di lapisan ini.
// ============================================================================

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../database/database_helper.dart';
import '../models/ringkasan_tugas.dart';
import '../models/status_tugas.dart';
import '../models/tugas.dart';

class TugasRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // READ: seluruh tugas, diurutkan dari tenggat paling awal.
  Future<List<Tugas>> getAll() async {
    final db = await _databaseHelper.database;

    final result = await db.query('tugas', orderBy: 'tenggat ASC');

    return result.map((map) => Tugas.fromMap(map)).toList();
  }

  // READ: satu tugas berdasarkan id.
  Future<Tugas?> getById(int id) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'tugas',
      where: 'id = ?', // Parameterized query -> aman dari SQL injection.
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return Tugas.fromMap(result.first);
  }

  // CREATE: menambahkan tugas baru. Return = id tugas baru.
  Future<int> insert(Tugas tugas) async {
    final db = await _databaseHelper.database;

    final data = tugas.toMap();
    data.remove('id'); // id diisi otomatis oleh AUTOINCREMENT.

    // abort: jika foreign key mata_kuliah_id tidak valid atau ada konflik,
    // database melempar error (tidak ada data yang masuk diam-diam).
    return await db.insert(
      'tugas',
      data,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  // UPDATE: memperbarui seluruh kolom tugas (kecuali id).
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

  // UPDATE KHUSUS: hanya mengubah kolom status (dan updated_at).
  Future<int> updateStatus(int id, String status) async {
    // Validasi di lapisan backend, bukan hanya mengandalkan UI.
    if (!StatusTugas.isValid(status)) {
      throw ArgumentError('Status tugas tidak valid.');
    }

    final db = await _databaseHelper.database;

    return await db.update(
      'tugas',
      {
        'status': status,
        // toIso8601String() -> format tanggal-waktu standar,
        // mis. '2026-12-17T10:30:00.000'.
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // DELETE: menghapus tugas berdasarkan id.
  Future<int> delete(int id) async {
    final db = await _databaseHelper.database;

    return await db.delete('tugas', where: 'id = ?', whereArgs: [id]);
  }

  // READ (pencarian): cari tugas yang judulnya mengandung keyword.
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

  // READ (filter): tugas milik satu mata kuliah tertentu.
  // Kolom mata_kuliah_id punya index, jadi query ini cepat.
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

  // READ (filter): tugas dengan status tertentu.
  Future<List<Tugas>> getByStatus(String status) {
    return getFiltered(status: status);
  }

  // READ (filter gabungan): bisa memfilter berdasarkan mata kuliah,
  // status, atau keduanya sekaligus.
  Future<List<Tugas>> getFiltered({int? mataKuliahId, String? status}) async {
    final db = await _databaseHelper.database;

    // Susun klausa WHERE secara dinamis, TETAPI nilainya selalu
    // dikirim lewat placeholder `?` + whereArgs (aman dari SQL injection).
    final kondisi = <String>[];
    final argumen = <Object?>[];

    if (mataKuliahId != null) {
      kondisi.add('mata_kuliah_id = ?');
      argumen.add(mataKuliahId);
    }

    if (status != null) {
      if (!StatusTugas.isValid(status)) {
        throw ArgumentError('Status tugas tidak valid.');
      }
      kondisi.add('status = ?');
      argumen.add(status);
    }

    final result = await db.query(
      'tugas',
      // join(' AND ') = semua kondisi harus terpenuhi.
      where: kondisi.isEmpty ? null : kondisi.join(' AND '),
      whereArgs: argumen.isEmpty ? null : argumen,
      orderBy: 'tenggat ASC',
    );

    return result.map((map) => Tugas.fromMap(map)).toList();
  }

  // READ (filter): tugas yang SUDAH melewati tenggat dan BELUM selesai.
  Future<List<Tugas>> getTerlambat() async {
    final db = await _databaseHelper.database;

    // Tenggat disimpan sebagai teks 'YYYY-MM-DD', sehingga perbandingan
    // teks `<` hasilnya sama dengan perbandingan tanggal.
    // Tugas dengan tenggat = hari ini TIDAK dianggap terlambat.
    final result = await db.query(
      'tugas',
      where: 'tenggat < ? AND status != ?',
      whereArgs: [_tanggalHariIni(), StatusTugas.selesai],
      orderBy: 'tenggat ASC',
    );

    return result.map((map) => Tugas.fromMap(map)).toList();
  }

  // READ (ringkasan): menghitung statistik tugas untuk dashboard.
  Future<RingkasanTugas> getRingkasan() async {
    final db = await _databaseHelper.database;

    // GROUP BY status -> SQLite mengembalikan satu baris per status
    // berisi status dan jumlahnya. COUNT(*) dihitung di database
    // (efisien: tidak perlu menarik semua baris ke Dart).
    final hasilStatus = await db.rawQuery(
      'SELECT status, COUNT(*) AS jumlah FROM tugas GROUP BY status',
    );

    var belumDikerjakan = 0;
    var dikerjakan = 0;
    var selesai = 0;

    for (final baris in hasilStatus) {
      final status = baris['status'] as String;
      final jumlah = baris['jumlah'] as int;

      switch (status) {
        case StatusTugas.belumDikerjakan:
          belumDikerjakan = jumlah;
        case StatusTugas.dikerjakan:
          dikerjakan = jumlah;
        case StatusTugas.selesai:
          selesai = jumlah;
      }
    }

    // Hitung tugas terlambat dengan aturan yang sama seperti getTerlambat().
    // Tetap memakai placeholder `?` walau nilainya bukan dari pengguna.
    final hasilTerlambat = await db.rawQuery(
      'SELECT COUNT(*) AS jumlah FROM tugas WHERE tenggat < ? AND status != ?',
      [_tanggalHariIni(), StatusTugas.selesai],
    );

    final terlambat = (hasilTerlambat.first['jumlah'] as int?) ?? 0;

    return RingkasanTugas(
      total: belumDikerjakan + dikerjakan + selesai,
      belumDikerjakan: belumDikerjakan,
      dikerjakan: dikerjakan,
      selesai: selesai,
      terlambat: terlambat,
    );
  }

  // Tanggal hari ini sebagai teks 'YYYY-MM-DD'.
  // padLeft memastikan bulan/tanggal 1 digit menjadi 2 digit
  // (mis. '7' -> '07'), supaya perbandingan teks tetap benar.
  String _tanggalHariIni() {
    final hariIni = DateTime.now();
    return '${hariIni.year.toString().padLeft(4, '0')}-'
        '${hariIni.month.toString().padLeft(2, '0')}-'
        '${hariIni.day.toString().padLeft(2, '0')}';
  }
}
