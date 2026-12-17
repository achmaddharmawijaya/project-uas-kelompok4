// ============================================================================
// FILE: lib/utils/validators.dart
// TANGGUNG JAWAB: kumpulan aturan validasi yang dipakai ViewModel.
//
// Semua fungsi di sini MELEMPAR ValidationException jika data tidak valid.
// Dengan begitu ViewModel cukup memanggil satu baris, lalu menangkap
// exception-nya dan mengubahnya menjadi state error untuk UI.
// ============================================================================

import '../exceptions/validation_exception.dart';
import '../models/mata_kuliah.dart';
import '../models/status_tugas.dart';
import '../models/tugas.dart';

class Validators {
  Validators._(); // Class statis: tidak perlu dibuat objeknya.

  // Batas semester yang dianggap wajar (1 = awal, 14 = maksimum umum).
  static const int semesterMinimal = 1;
  static const int semesterMaksimal = 14;

  // Validasi data mata kuliah sebelum disimpan.
  static void validasiMataKuliah(MataKuliah mataKuliah) {
    // trim() membuang spasi di awal/akhir -> "   " dianggap kosong.
    if (mataKuliah.kode.trim().isEmpty) {
      throw const ValidationException('Kode mata kuliah wajib diisi.');
    }

    if (mataKuliah.nama.trim().isEmpty) {
      throw const ValidationException('Nama mata kuliah wajib diisi.');
    }

    if (mataKuliah.semester < semesterMinimal ||
        mataKuliah.semester > semesterMaksimal) {
      throw ValidationException(
        'Semester harus berupa angka antara $semesterMinimal dan $semesterMaksimal.',
      );
    }

    // `dosen` opsional -> tidak divalidasi.
  }

  // Validasi data tugas sebelum disimpan.
  static void validasiTugas(Tugas tugas) {
    if (tugas.judul.trim().isEmpty) {
      throw const ValidationException('Judul tugas wajib diisi.');
    }

    if (tugas.mataKuliahId <= 0) {
      throw const ValidationException('Mata kuliah tugas tidak valid.');
    }

    if (!StatusTugas.isValid(tugas.status)) {
      throw const ValidationException('Status tugas tidak valid.');
    }

    if (!isTanggalValid(tugas.tenggat)) {
      throw const ValidationException(
        'Tenggat harus berupa tanggal valid dengan format YYYY-MM-DD.',
      );
    }
  }

  // Validasi status (mis. pada operasi ubah status).
  static void validasiStatus(String status) {
    if (!StatusTugas.isValid(status)) {
      throw const ValidationException('Status tugas tidak valid.');
    }
  }

  // Validasi id (mis. pada operasi update/hapus/detail).
  static void validasiId(int? id, String namaEntitas) {
    if (id == null || id <= 0) {
      throw ValidationException('ID $namaEntitas tidak valid.');
    }
  }

  // Memeriksa apakah teks berupa tanggal valid berformat YYYY-MM-DD.
  static bool isTanggalValid(String nilai) {
    // 1) Cek bentuknya dulu: 4 digit - 2 digit - 2 digit.
    final pola = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    if (!pola.hasMatch(nilai)) {
      return false;
    }

    // 2) Cek apakah benar-benar tanggal yang ada.
    final tanggal = DateTime.tryParse(nilai);
    if (tanggal == null) {
      return false;
    }

    // 3) DateTime bisa "bergulir" untuk tanggal yang tidak ada
    //    (mis. 2026-02-30 menjadi 2 Maret). Bandingkan ulang tiap bagian
    //    agar tanggal semacam itu ditolak.
    return tanggal.year == int.parse(nilai.substring(0, 4)) &&
        tanggal.month == int.parse(nilai.substring(5, 7)) &&
        tanggal.day == int.parse(nilai.substring(8, 10));
  }
}
