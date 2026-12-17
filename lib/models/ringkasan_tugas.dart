// ============================================================================
// FILE: lib/models/ringkasan_tugas.dart
// TANGGUNG JAWAB: menampung hasil perhitungan statistik tugas
// (dipakai untuk dashboard: total, per status, dan jumlah terlambat).
// ============================================================================

import 'status_tugas.dart';

class RingkasanTugas {
  final int total; // Jumlah seluruh tugas.
  final int belumDikerjakan;
  final int dikerjakan;
  final int selesai;
  final int terlambat; // Tenggat sudah lewat dan status bukan 'selesai'.

  const RingkasanTugas({
    required this.total,
    required this.belumDikerjakan,
    required this.dikerjakan,
    required this.selesai,
    required this.terlambat,
  });

  // Nilai awal (semua nol). Berguna sebelum data dimuat dari database.
  const RingkasanTugas.kosong()
    : total = 0,
      belumDikerjakan = 0,
      dikerjakan = 0,
      selesai = 0,
      terlambat = 0;

  // Mengambil jumlah tugas untuk status tertentu.
  // Mengembalikan 0 jika status tidak dikenal.
  int jumlahPerStatus(String status) {
    switch (status) {
      case StatusTugas.belumDikerjakan:
        return belumDikerjakan;
      case StatusTugas.dikerjakan:
        return dikerjakan;
      case StatusTugas.selesai:
        return selesai;
      default:
        return 0;
    }
  }
}
