// ============================================================================
// FILE: lib/exceptions/validation_exception.dart
// TANGGUNG JAWAB: jenis error khusus untuk data yang tidak lolos validasi.
//
// Bedanya dengan DatabaseException:
// - ValidationException -> kesalahan aturan bisnis (mis. kode kosong,
//   semester di luar rentang, status tidak dikenal).
// - DatabaseException    -> kegagalan dari mesin database (mis. kode duplikat
//   karena constraint UNIQUE, atau hapus ditolak foreign key).
// Memisahkan keduanya membuat ViewModel bisa menampilkan pesan yang tepat.
// ============================================================================

class ValidationException implements Exception {
  // Pesan yang aman ditampilkan ke pengguna (bahasa manusia).
  final String message;

  const ValidationException(this.message);

  // toString dipakai saat exception dicetak atau ditulis ke log.
  @override
  String toString() => message;
}
