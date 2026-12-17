// ============================================================================
// FILE: lib/viewmodels/tugas_viewmodel.dart
// TANGGUNG JAWAB: mengelola state fitur tugas (daftar, filter, ringkasan,
// loading, error), memanggil repository, dan menjalankan validasi.
//
// ALUR DATA: View -> ViewModel ini -> Repository -> SQLite
//            SQLite -> Repository -> ViewModel ini -> View
// ============================================================================

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../exceptions/validation_exception.dart';
import '../models/ringkasan_tugas.dart';
import '../models/tugas.dart';
import '../repositories/mata_kuliah_repository.dart';
import '../repositories/tugas_repository.dart';
import '../utils/validators.dart';
import 'base_viewmodel.dart';

class TugasViewModel extends BaseViewModel {
  // Repository bisa disuntik dari luar (untuk test) atau dibuat default.
  TugasViewModel({
    TugasRepository? tugasRepository,
    MataKuliahRepository? mataKuliahRepository,
  }) : _tugasRepository = tugasRepository ?? TugasRepository(),
       _mataKuliahRepository = mataKuliahRepository ?? MataKuliahRepository();

  final TugasRepository _tugasRepository;
  final MataKuliahRepository _mataKuliahRepository;

  List<Tugas> _daftarTugas = const [];
  RingkasanTugas _ringkasan = const RingkasanTugas.kosong();

  // Filter aktif: null berarti tidak difilter.
  int? _filterMataKuliahId;
  String? _filterStatus;

  // ---- State yang bisa dibaca UI -------------------------------------------
  List<Tugas> get daftarTugas => List.unmodifiable(_daftarTugas);

  RingkasanTugas get ringkasan => _ringkasan;

  int? get filterMataKuliahId => _filterMataKuliahId;

  String? get filterStatus => _filterStatus;

  // State "data kosong": tidak loading, tidak error, dan daftar kosong.
  bool get isEmpty => !isLoading && pesanError == null && _daftarTugas.isEmpty;

  // ---- Aksi ---------------------------------------------------------------

  // Memuat semua tugas (filter dikosongkan).
  Future<void> muatSemua() async {
    _filterMataKuliahId = null;
    _filterStatus = null;
    await _muatDaftarDanRingkasan();
  }

  // Memfilter tugas berdasarkan mata kuliah (null = hapus filter).
  Future<void> filterByMataKuliah(int? mataKuliahId) async {
    _filterMataKuliahId = mataKuliahId;
    await _muatDaftarDanRingkasan();
  }

  // Memfilter tugas berdasarkan status (null = hapus filter).
  Future<void> filterByStatus(String? status) async {
    _filterStatus = status;
    await _muatDaftarDanRingkasan();
  }

  // Memuat khusus tugas yang terlambat (tenggat lewat & belum selesai).
  Future<void> muatTerlambat() async {
    await jalankanOperasi(() async {
      _filterMataKuliahId = null;
      _filterStatus = null;
      _daftarTugas = await _tugasRepository.getTerlambat();
      _ringkasan = await _tugasRepository.getRingkasan();
    });
  }

  // Mencari tugas berdasarkan judul. Keyword kosong -> tampilkan semua.
  Future<void> cari(String keyword) async {
    final kataKunci = keyword.trim();
    if (kataKunci.isEmpty) {
      await muatSemua();
      return;
    }

    await jalankanOperasi(() async {
      _daftarTugas = await _tugasRepository.search(kataKunci);
    });
  }

  // Menambah tugas baru.
  Future<bool> tambah(Tugas tugas) {
    return jalankanOperasi(() async {
      Validators.validasiTugas(tugas);
      await _pastikanMataKuliahValid(tugas.mataKuliahId);

      // Lengkapi timestamp secara otomatis jika pemanggil belum mengisinya.
      final sekarang = DateTime.now().toIso8601String();
      final tugasBaru = tugas.copyWith(
        createdAt: tugas.createdAt.isEmpty ? sekarang : tugas.createdAt,
        updatedAt: sekarang,
      );

      await _tugasRepository.insert(tugasBaru);
      await _muatUlangData();
    }, pesanSukses: 'Tugas berhasil ditambahkan.');
  }

  // Mengubah tugas yang sudah ada (wajib punya id).
  Future<bool> ubah(Tugas tugas) {
    return jalankanOperasi(() async {
      Validators.validasiId(tugas.id, 'tugas');
      Validators.validasiTugas(tugas);
      await _pastikanMataKuliahValid(tugas.mataKuliahId);

      // updated_at selalu diperbarui saat data diubah.
      await _tugasRepository.update(
        tugas.copyWith(updatedAt: DateTime.now().toIso8601String()),
      );
      await _muatUlangData();
    }, pesanSukses: 'Tugas berhasil diubah.');
  }

  // Mengubah status pengerjaan tugas.
  Future<bool> ubahStatus(int id, String status) {
    return jalankanOperasi(() async {
      Validators.validasiId(id, 'tugas');
      Validators.validasiStatus(status);

      final jumlahDiubah = await _tugasRepository.updateStatus(id, status);
      if (jumlahDiubah == 0) {
        throw ValidationException('Tugas dengan ID $id tidak ditemukan.');
      }

      await _muatUlangData();
    }, pesanSukses: 'Status tugas berhasil diubah.');
  }

  // Menghapus tugas.
  Future<bool> hapus(int id) {
    return jalankanOperasi(() async {
      Validators.validasiId(id, 'tugas');
      await _tugasRepository.delete(id);
      await _muatUlangData();
    }, pesanSukses: 'Tugas berhasil dihapus.');
  }

  // ---- Helper privat ------------------------------------------------------

  // Memastikan tugas benar-benar milik mata kuliah yang ada.
  // Foreign key di database juga menjaganya, tetapi pengecekan ini
  // memberi pesan error yang lebih jelas lebih awal.
  Future<void> _pastikanMataKuliahValid(int mataKuliahId) async {
    final mataKuliah = await _mataKuliahRepository.getById(mataKuliahId);
    if (mataKuliah == null) {
      throw ValidationException(
        'Mata kuliah dengan ID $mataKuliahId tidak ditemukan.',
      );
    }
  }

  // Muat daftar sesuai filter aktif + ringkasan.
  Future<void> _muatDaftarDanRingkasan() async {
    await jalankanOperasi(() async {
      _daftarTugas = await _tugasRepository.getFiltered(
        mataKuliahId: _filterMataKuliahId,
        status: _filterStatus,
      );
      _ringkasan = await _tugasRepository.getRingkasan();
    });
  }

  // Segarkan data setelah insert/update/delete/status berubah,
  // agar daftar DAN ringkasan selalu konsisten dengan isi database.
  Future<void> _muatUlangData() async {
    _daftarTugas = await _tugasRepository.getFiltered(
      mataKuliahId: _filterMataKuliahId,
      status: _filterStatus,
    );
    _ringkasan = await _tugasRepository.getRingkasan();
  }

  // Menerjemahkan error database menjadi pesan yang bisa dipahami pengguna.
  @override
  String terjemahkanErrorDatabase(DatabaseException e) {
    final pesan = e.toString().toLowerCase();

    if (pesan.contains('foreign key')) {
      return 'Mata kuliah untuk tugas ini tidak valid atau sudah dihapus.';
    }

    if (pesan.contains('check')) {
      return 'Status tugas tidak valid.';
    }

    return 'Terjadi kesalahan pada database: $e';
  }
}
