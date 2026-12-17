// ============================================================================
// FILE: test/tugas_rules_test.dart
// TANGGUNG JAWAB: menguji aturan bisnis Pilihan B untuk tugas:
// - aturan tugas terlambat (tenggat lewat & belum selesai),
// - tugas selesai tidak dianggap terlambat,
// - validasi status,
// - ringkasan (total, per status, terlambat),
// - filter gabungan,
// - persistensi data setelah database dibuka ulang,
// - penghapusan mata kuliah yang masih punya tugas.
//
// Test dibuat DETERMINISTIK: memakai tanggal tetap di masa lalu
// (2000-01-01) atau masa depan (2999-...), bukan tanggal acak.
// ============================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:projek_uas/database/database_helper.dart';
import 'package:projek_uas/models/mata_kuliah.dart';
import 'package:projek_uas/models/status_tugas.dart';
import 'package:projek_uas/models/tugas.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' show DatabaseException;

import 'test_helper.dart';

void main() {
  // Binding Flutter harus siap sebelum memakai MethodChannel (mock path_provider).
  TestWidgetsFlutterBinding.ensureInitialized();

  final env = TestEnvironment();

  // setUp/tearDown dijalankan sebelum/sesudah SETIAP test.
  setUp(env.setUp);
  tearDown(env.tearDown);

  // ---- Helper kecil untuk membuat data uji --------------------------------

  // Membuat mata kuliah dan mengembalikan id-nya.
  Future<int> buatMataKuliah({String kode = 'IF200'}) {
    return env.mataKuliahRepository.insert(
      MataKuliah(kode: kode, nama: 'Mata Kuliah $kode', semester: 3),
    );
  }

  // Membuat tugas dan mengembalikan id-nya.
  Future<int> buatTugas({
    required int mataKuliahId,
    required String tenggat,
    String status = StatusTugas.belumDikerjakan,
    String judul = 'Tugas contoh',
  }) {
    final sekarang = DateTime.now().toIso8601String();
    return env.tugasRepository.insert(
      Tugas(
        mataKuliahId: mataKuliahId,
        judul: judul,
        tenggat: tenggat,
        status: status,
        createdAt: sekarang,
        updatedAt: sekarang,
      ),
    );
  }

  // ---- Aturan keterlambatan ----------------------------------------------

  test(
    'Tugas dengan tenggat lampau dan belum selesai dianggap terlambat',
    () async {
      final mataKuliahId = await buatMataKuliah();
      final tugasId = await buatTugas(
        mataKuliahId: mataKuliahId,
        tenggat: '2000-01-01', // Jauh di masa lalu -> pasti sudah lewat.
      );

      final tugas = await env.tugasRepository.getById(tugasId);

      expect(tugas, isNotNull);
      // Aturan domain di model.
      expect(tugas!.isTerlambat, isTrue);
      // Aturan yang sama saat query ke database.
      final daftarTerlambat = await env.tugasRepository.getTerlambat();
      expect(daftarTerlambat.map((t) => t.id), contains(tugasId));
    },
  );

  test(
    'Tugas selesai tidak dianggap terlambat walau tenggatnya lewat',
    () async {
      final mataKuliahId = await buatMataKuliah();
      final tugasId = await buatTugas(
        mataKuliahId: mataKuliahId,
        tenggat: '2000-01-01',
        status: StatusTugas.selesai,
      );

      final tugas = await env.tugasRepository.getById(tugasId);

      expect(tugas!.isTerlambat, isFalse);
      final daftarTerlambat = await env.tugasRepository.getTerlambat();
      expect(daftarTerlambat.map((t) => t.id), isNot(contains(tugasId)));
    },
  );

  test('Tugas yang tenggatnya hari ini belum dianggap terlambat', () async {
    final mataKuliahId = await buatMataKuliah();

    // Susun tanggal hari ini dengan format yang sama seperti database.
    final hariIni = DateTime.now();
    final tanggalHariIni =
        '${hariIni.year.toString().padLeft(4, '0')}-'
        '${hariIni.month.toString().padLeft(2, '0')}-'
        '${hariIni.day.toString().padLeft(2, '0')}';

    final tugasId = await buatTugas(
      mataKuliahId: mataKuliahId,
      tenggat: tanggalHariIni,
    );

    final tugas = await env.tugasRepository.getById(tugasId);
    expect(tugas!.isTerlambat, isFalse);
  });

  // ---- Validasi status ---------------------------------------------------

  test('Status tugas yang tidak dikenal ditolak', () async {
    final mataKuliahId = await buatMataKuliah();
    final tugasId = await buatTugas(
      mataKuliahId: mataKuliahId,
      tenggat: '2999-01-01',
    );

    // updateStatus & getByStatus sama-sama menolak status tidak valid
    // lewat ArgumentError (lapisan backend, bukan hanya UI).
    expect(
      () => env.tugasRepository.updateStatus(tugasId, 'status_ngawur'),
      throwsArgumentError,
    );
    expect(
      () => env.tugasRepository.getByStatus('status_ngawur'),
      throwsArgumentError,
    );
  });

  // ---- Ringkasan ---------------------------------------------------------

  test('Ringkasan menghitung total, per status, dan terlambat', () async {
    final mataKuliahId = await buatMataKuliah();

    // 2 belum dikerjakan (1 terlambat), 1 dikerjakan, 1 selesai
    // (tenggat lewat tetapi TIDAK dihitung terlambat).
    await buatTugas(mataKuliahId: mataKuliahId, tenggat: '2000-01-01');
    await buatTugas(mataKuliahId: mataKuliahId, tenggat: '2999-12-31');
    await buatTugas(
      mataKuliahId: mataKuliahId,
      tenggat: '2999-12-31',
      status: StatusTugas.dikerjakan,
    );
    await buatTugas(
      mataKuliahId: mataKuliahId,
      tenggat: '2000-01-01',
      status: StatusTugas.selesai,
    );

    final ringkasan = await env.tugasRepository.getRingkasan();

    expect(ringkasan.total, 4);
    expect(ringkasan.belumDikerjakan, 2);
    expect(ringkasan.dikerjakan, 1);
    expect(ringkasan.selesai, 1);
    expect(ringkasan.terlambat, 1); // hanya yang belum selesai
    expect(ringkasan.jumlahPerStatus(StatusTugas.selesai), 1);
  });

  // ---- Filter gabungan ---------------------------------------------------

  test('Filter gabungan mata kuliah dan status', () async {
    final mk1 = await buatMataKuliah(kode: 'IF201');
    final mk2 = await buatMataKuliah(kode: 'IF202');

    await buatTugas(mataKuliahId: mk1, tenggat: '2027-01-01');
    await buatTugas(
      mataKuliahId: mk1,
      tenggat: '2027-01-02',
      status: StatusTugas.selesai,
    );
    await buatTugas(mataKuliahId: mk2, tenggat: '2027-01-03');

    final hasil = await env.tugasRepository.getFiltered(
      mataKuliahId: mk1,
      status: StatusTugas.belumDikerjakan,
    );

    expect(hasil, hasLength(1));
    expect(hasil.first.mataKuliahId, mk1);
  });

  // ---- Persistensi -------------------------------------------------------

  test('Data tetap ada setelah database ditutup dan dibuka kembali', () async {
    final mataKuliahId = await buatMataKuliah(kode: 'IF203');
    final tugasId = await buatTugas(
      mataKuliahId: mataKuliahId,
      tenggat: '2027-02-01',
    );

    // Tutup koneksi -> meniru aplikasi ditutup.
    await DatabaseHelper.instance.close();

    // Buka lagi -> meniru aplikasi dijalankan ulang.
    // getById akan memicu DatabaseHelper membuka file database yang sama.
    final tugasSetelahBukaUlang = await env.tugasRepository.getById(tugasId);
    final mataKuliahSetelahBukaUlang = await env.mataKuliahRepository.getById(
      mataKuliahId,
    );

    expect(tugasSetelahBukaUlang, isNotNull);
    expect(tugasSetelahBukaUlang!.judul, 'Tugas contoh');
    expect(mataKuliahSetelahBukaUlang, isNotNull);
    expect(mataKuliahSetelahBukaUlang!.kode, 'IF203');
  });

  // ---- Integritas relasi -------------------------------------------------

  test('Mata kuliah yang masih punya tugas tidak bisa dihapus', () async {
    final mataKuliahId = await buatMataKuliah(kode: 'IF204');
    await buatTugas(mataKuliahId: mataKuliahId, tenggat: '2027-03-01');

    // ON DELETE RESTRICT -> database menolak dengan DatabaseException.
    expect(
      () => env.mataKuliahRepository.delete(mataKuliahId),
      throwsA(isA<DatabaseException>()),
    );
  });
}
