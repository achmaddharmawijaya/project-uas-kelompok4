// ============================================================================
// FILE: lib/models/mata_kuliah.dart
// TANGGUNG JAWAB: merepresentasikan satu baris data mata kuliah di memori,
// sekaligus mengubahnya ke/dari bentuk Map yang dipakai SQLite.
// ============================================================================

class MataKuliah {
  // `final` = nilainya tidak bisa diubah setelah objek dibuat (immutable).
  // `int?` = id boleh null, karena saat data baru belum disimpan
  // ke database, id belum ada (dibuat otomatis oleh SQLite).
  final int? id;
  final String kode;
  final String nama;
  final String? dosen; // Opsional -> boleh null.
  final int semester;

  // Constructor `const` memungkinkan objek dibuat saat compile-time
  // (hemat resource) selama semua nilainya konstanta.
  const MataKuliah({
    this.id,
    required this.kode, // `required` = wajib diisi saat membuat objek.
    required this.nama,
    this.dosen,
    required this.semester,
  });

  // Mengubah objek MataKuliah menjadi Map (key = nama kolom tabel)
  // agar bisa langsung dipakai perintah insert/update SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'kode': kode,
      'nama': nama,
      'dosen': dosen,
      'semester': semester,
    };
  }

  // Kebalikan dari toMap(): mengubah hasil query SQLite (Map)
  // menjadi objek MataKuliah. `factory` = constructor khusus yang
  // tidak selalu membuat instance baru dari parameter biasa.
  factory MataKuliah.fromMap(Map<String, dynamic> map) {
    return MataKuliah(
      // `as int?` = cast: beri tahu compiler tipe data aslinya.
      id: map['id'] as int?,
      kode: map['kode'] as String,
      nama: map['nama'] as String,
      dosen: map['dosen'] as String?,
      semester: map['semester'] as int,
    );
  }
}
