// ============================================================================
// FILE: lib/models/status_tugas.dart
// TANGGUNG JAWAB: mendefinisikan nilai status tugas yang diizinkan.
//
// Kenapa dipusatkan di sini?
// Supaya string status ditulis SATU kali saja dan dipakai bersama oleh
// model, repository, ViewModel, dan test. Dengan begitu tidak ada typo
// seperti 'selesai ' (pakai spasi) yang sulit dilacak.
// Nilai ini HARUS sama dengan aturan CHECK pada tabel `tugas`.
// ============================================================================

class StatusTugas {
  // Constructor privat: class ini hanya wadah konstanta,
  // tidak perlu (dan tidak boleh) dibuat objeknya.
  StatusTugas._();

  static const String belumDikerjakan = 'belum_dikerjakan';
  static const String dikerjakan = 'dikerjakan';
  static const String selesai = 'selesai';

  // Daftar lengkap semua status, dipakai untuk validasi dan perulangan.
  static const List<String> semuaNilai = [belumDikerjakan, dikerjakan, selesai];

  // Helper: apakah `status` termasuk nilai yang diizinkan?
  static bool isValid(String status) => semuaNilai.contains(status);
}
