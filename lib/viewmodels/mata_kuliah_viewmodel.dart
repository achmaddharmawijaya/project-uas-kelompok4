// ============================================================================
// FILE: lib/viewmodels/mata_kuliah_viewmodel.dart
// TANGGUNG JAWAB: mengelola state fitur mata kuliah (daftar, detail,
// loading, error), memanggil repository, dan menjalankan validasi.
//
// ALUR DATA: View -> ViewModel ini -> Repository -> SQLite
//            SQLite -> Repository -> ViewModel ini -> View
// ============================================================================

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../exceptions/validation_exception.dart';
import '../models/mata_kuliah.dart';
import '../repositories/mata_kuliah_repository.dart';
import '../utils/validators.dart';
import 'base_viewmodel.dart';

class MataKuliahViewModel extends BaseViewModel {
  // Repository bisa disuntik dari luar (dipakai saat test),
  // atau dibuat default jika tidak diberikan.
  MataKuliahViewModel({MataKuliahRepository? repository})
    : _repository = repository ?? MataKuliahRepository();

  final MataKuliahRepository _repository;

  List<MataKuliah> _daftarMataKuliah = const [];
  MataKuliah? _detail;

  // ---- State yang bisa dibaca UI -------------------------------------------
  List<MataKuliah> get daftarMataKuliah => List.unmodifiable(_daftarMataKuliah);

  MataKuliah? get detail => _detail;

  // State "data kosong": tidak sedang loading, tidak error, dan daftar kosong.
  bool get isEmpty =>
      !isLoading && pesanError == null && _daftarMataKuliah.isEmpty;

  // ---- Aksi ---------------------------------------------------------------

  // Memuat seluruh mata kuliah (urutan nama A-Z dari repository).
  Future<void> muatSemua() async {
    await jalankanOperasi(() async {
      _daftarMataKuliah = await _repository.getAll();
    });
  }

  // Memuat satu mata kuliah beserta detailnya berdasarkan id.
  Future<void> muatDetail(int id) async {
    await jalankanOperasi(() async {
      _detail = await _repository.getById(id);
      if (_detail == null) {
        throw ValidationException('Mata kuliah dengan ID $id tidak ditemukan.');
      }
    });
  }

  // Mencari mata kuliah berdasarkan kode atau nama.
  // Keyword kosong -> tampilkan semua.
  Future<void> cari(String keyword) async {
    final kataKunci = keyword.trim();
    if (kataKunci.isEmpty) {
      await muatSemua();
      return;
    }

    await jalankanOperasi(() async {
      _daftarMataKuliah = await _repository.search(kataKunci);
    });
  }

  // Menambah mata kuliah baru.
  // Return true jika berhasil, false jika validasi/database gagal.
  Future<bool> tambah(MataKuliah mataKuliah) {
    return jalankanOperasi(() async {
      Validators.validasiMataKuliah(mataKuliah);
      await _pastikanKodeUnik(mataKuliah.kode, idSaatIni: null);
      await _repository.insert(mataKuliah);
      await _muatUlangDaftar();
    }, pesanSukses: 'Mata kuliah berhasil ditambahkan.');
  }

  // Mengubah mata kuliah yang sudah ada (wajib punya id).
  Future<bool> ubah(MataKuliah mataKuliah) {
    return jalankanOperasi(() async {
      Validators.validasiId(mataKuliah.id, 'mata kuliah');
      Validators.validasiMataKuliah(mataKuliah);
      await _pastikanKodeUnik(mataKuliah.kode, idSaatIni: mataKuliah.id);
      await _repository.update(mataKuliah);
      await _muatUlangDaftar();
    }, pesanSukses: 'Mata kuliah berhasil diubah.');
  }

  // Menghapus mata kuliah.
  // Jika masih ada tugas terkait, database menolak (ON DELETE RESTRICT)
  // dan pesan errornya diterjemahkan di terjemahkanErrorDatabase().
  Future<bool> hapus(int id) {
    return jalankanOperasi(() async {
      Validators.validasiId(id, 'mata kuliah');
      await _repository.delete(id);
      await _muatUlangDaftar();
    }, pesanSukses: 'Mata kuliah berhasil dihapus.');
  }

  // ---- Helper privat ------------------------------------------------------

  // Memastikan kode belum dipakai mata kuliah lain.
  // Saat update, baris dengan id yang sama tidak dianggap duplikat.
  Future<void> _pastikanKodeUnik(String kode, {int? idSaatIni}) async {
    final kodeRapi = kode.trim();
    final existing = await _repository.getByKode(kodeRapi);

    if (existing != null && existing.id != idSaatIni) {
      throw ValidationException('Kode mata kuliah "$kodeRapi" sudah dipakai.');
    }
  }

  // Menyegarkan daftar (dan detail jika sedang dibuka) setelah data berubah,
  // supaya UI yang mendengarkan ViewModel ini selalu menerima data terbaru.
  Future<void> _muatUlangDaftar() async {
    _daftarMataKuliah = await _repository.getAll();

    final idDetail = _detail?.id;
    if (idDetail != null) {
      _detail = await _repository.getById(idDetail);
    }
  }

  // Menerjemahkan error database menjadi pesan yang bisa dipahami pengguna.
  @override
  String terjemahkanErrorDatabase(DatabaseException e) {
    final pesan = e.toString().toLowerCase();

    if (pesan.contains('unique')) {
      return 'Kode mata kuliah sudah dipakai. Gunakan kode lain.';
    }

    if (pesan.contains('foreign key')) {
      return 'Mata kuliah masih memiliki tugas sehingga tidak dapat dihapus.';
    }

    return 'Terjadi kesalahan pada database: $e';
  }
}
