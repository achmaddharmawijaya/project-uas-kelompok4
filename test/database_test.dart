// ============================================================================
// FILE: test/database_test.dart
// TANGGUNG JAWAB: menguji lapisan database + repository secara otomatis
// dengan `flutter test`.
//
// Konsep penting:
// - setUp()   : dijalankan SEBELUM setiap test (menyiapkan data bersih).
// - tearDown(): dijalankan SESUDAH setiap test (membersihkan sisa data).
// - expect()  : menyatakan hasil yang diharapkan; test gagal jika tidak cocok.
// ============================================================================

import 'dart:io'; // Untuk membuat/menghapus folder temporary.

import 'package:flutter/services.dart'; // MethodChannel: dipakai untuk memalsukan path_provider.
import 'package:flutter_test/flutter_test.dart'; // Framework test + expect().
import 'package:projek_uas/database/database_helper.dart';
import 'package:projek_uas/models/mata_kuliah.dart';
import 'package:projek_uas/models/tugas.dart';
import 'package:projek_uas/repositories/mata_kuliah_repository.dart';
import 'package:projek_uas/repositories/tugas_repository.dart';
import 'package:sqflite/sqflite.dart'; // Untuk mengenali DatabaseException.

void main() {
  // Wajib dipanggil sebelum test yang memakai fitur Flutter
  // (MethodChannel, plugin, dll) supaya binding-nya siap.
  TestWidgetsFlutterBinding.ensureInitialized();

  // path_provider adalah plugin native; di test tidak ada perangkat asli,
  // jadi kita "palsukan" channel-nya agar mengembalikan folder temporary.
  final pathProviderChannel = const MethodChannel(
    'plugins.flutter.io/path_provider',
  );

  // Messenger untuk memasang (mock) handler pada channel di atas.
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Directory temporaryDirectory; // `late` = diisi nanti, sebelum dipakai.
  late MataKuliahRepository mataKuliahRepository;
  late TugasRepository tugasRepository;

  // --- Persiapan sebelum tiap test -------------------------------------------
  setUp(() async {
    // Buat folder temporary baru yang unik untuk tiap test,
    // sehingga tiap test memakai database yang bersih & terpisah.
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'pengelola_tugas_test_',
    );

    // Ketika kode memanggil path_provider, kembalikan folder temporary tadi.
    // Hasilnya: file .db test tidak mengotori data aplikasi asli.
    messenger.setMockMethodCallHandler(pathProviderChannel, (call) async {
      return temporaryDirectory.path;
    });

    // Instance repository baru; keduanya memakai DatabaseHelper singleton.
    mataKuliahRepository = MataKuliahRepository();
    tugasRepository = TugasRepository();
  });

  // --- Pembersihan setelah tiap test -----------------------------------------
  tearDown(() async {
    // Tutup koneksi database dulu (file tidak bisa dihapus saat masih dibuka).
    await DatabaseHelper.instance.close();

    // Lepas mock handler agar tidak memengaruhi test lain.
    messenger.setMockMethodCallHandler(pathProviderChannel, null);

    // Hapus folder temporary beserta isinya (recursive).
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  // TEST 1 --------------------------------------------------------------------
  // Memastikan data mata kuliah bisa disimpan lalu dibaca kembali.
  test('Menambahkan dan membaca mata kuliah', () async {
    // Objek tanpa id: id nanti dibuat oleh SQLite.
    final mataKuliah = MataKuliah(
      kode: 'IF101',
      nama: 'Pemrograman Mobile',
      dosen: 'Bapak Andi',
      semester: 3,
    );

    // insert() mengembalikan id baris baru.
    final id = await mataKuliahRepository.insert(mataKuliah);
    final hasil = await mataKuliahRepository.getById(id);

    // expect(nilai, matcher): pastikan hasil sesuai harapan.
    // isNotNull = tidak boleh null (data harus ditemukan).
    expect(hasil, isNotNull);
    expect(hasil!.kode, 'IF101'); // `!` = yakin tidak null.
    expect(hasil.nama, 'Pemrograman Mobile');
  });

  // TEST 2 --------------------------------------------------------------------
  // Memastikan foreign key bekerja: mata kuliah yang masih punya tugas
  // TIDAK boleh dihapus (ON DELETE RESTRICT).
  test(
    'Tugas terhubung dengan mata kuliah dan membatasi penghapusan',
    () async {
      final mataKuliahId = await mataKuliahRepository.insert(
        const MataKuliah(kode: 'IF102', nama: 'Basis Data', semester: 3),
      );

      // Waktu sekarang dalam format ISO-8601 untuk kolom created_at/updated_at.
      final sekarang = DateTime.now().toIso8601String();

      final tugasId = await tugasRepository.insert(
        Tugas(
          mataKuliahId: mataKuliahId, // Tugas mengacu ke mata kuliah di atas.
          judul: 'Membuat ERD',
          tenggat: '2027-01-10',
          createdAt: sekarang,
          updatedAt: sekarang,
        ),
      );

      final hasilTugas = await tugasRepository.getById(tugasId);

      expect(hasilTugas, isNotNull);
      // Pastikan relasi tersimpan benar.
      expect(hasilTugas!.mataKuliahId, mataKuliahId);

      // Menuatapkan bahwa delete() MELEMPAR DatabaseException.
      // Bungkus dalam fungsi tanpa memanggilnya; framework test yang akan
      // memanggilnya dan memeriksa error yang muncul.
      expect(
        () => mataKuliahRepository.delete(mataKuliahId),
        throwsA(isA<DatabaseException>()),
      );
    },
  );

  // TEST 3 ----------------------------------------------------------------------
  // Memastikan update dan delete mata kuliah mengubah jumlah baris yang benar
  // dan datanya benar-benar hilang setelah dihapus.
  test('Mengubah dan menghapus mata kuliah', () async {
    final id = await mataKuliahRepository.insert(
      const MataKuliah(kode: 'IF103', nama: 'Pemrograman Dasar', semester: 1),
    );

    // Update harus menyertakan id lama + data baru.
    final jumlahDiubah = await mataKuliahRepository.update(
      MataKuliah(
        id: id,
        kode: 'IF103',
        nama: 'Pemrograman Lanjut',
        semester: 2,
      ),
    );

    // Satu baris berubah -> hasil update = 1.
    expect(jumlahDiubah, 1);

    // Baca ulang untuk memastikan perubahan benar-benar tersimpan.
    final hasil = await mataKuliahRepository.getById(id);
    expect(hasil!.nama, 'Pemrograman Lanjut');
    expect(hasil.semester, 2);

    // Hapus -> satu baris terhapus.
    final jumlahDihapus = await mataKuliahRepository.delete(id);
    expect(jumlahDihapus, 1);

    // Setelah dihapus, getById harus mengembalikan null.
    final dataSetelahHapus = await mataKuliahRepository.getById(id);
    expect(dataSetelahHapus, isNull);
  });

  // TEST 4 ----------------------------------------------------------------------
  // Memastikan status tugas bisa diubah lewat updateStatus().
  test('Mengubah status tugas', () async {
    final mataKuliahId = await mataKuliahRepository.insert(
      const MataKuliah(
        kode: 'IF104',
        nama: 'Pengujian Perangkat Lunak',
        semester: 4,
      ),
    );

    final sekarang = DateTime.now().toIso8601String();

    final tugasId = await tugasRepository.insert(
      Tugas(
        mataKuliahId: mataKuliahId,
        judul: 'Membuat Unit Test',
        tenggat: '2027-01-20',
        createdAt: sekarang,
        updatedAt: sekarang,
      ),
    );

    // Ubah status menjadi 'selesai'.
    final jumlahDiubah = await tugasRepository.updateStatus(tugasId, 'selesai');

    expect(jumlahDiubah, 1);

    // Pastikan status tersimpan di database.
    final hasil = await tugasRepository.getById(tugasId);
    expect(hasil!.status, 'selesai');
  });

  // CATATAN: test di atas belum mencakup beberapa aturan dari dokumen tugas,
  // misalnya: validasi status tidak valid, tugas terlambat, tugas selesai tidak
  // dianggap terlambat, persistensi setelah dibuka ulang, dan refresh state.
  // Bagian tersebut bisa ditambahkan sebagai test baru nanti.
}
