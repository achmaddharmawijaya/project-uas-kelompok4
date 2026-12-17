// ============================================================================
// FILE: lib/models/tugas.dart
// TANGGUNG JAWAB: merepresentasikan satu baris data tugas di memori,
// konversi ke/dari Map SQLite, serta aturan domain "tugas terlambat".
// ============================================================================

class Tugas {
  final int? id; // Null selama tugas belum disimpan (id dibuat SQLite).
  final int mataKuliahId; // Foreign key ke tabel mata_kuliah.
  final String judul;
  final String? deskripsi; // Opsional.
  final String tenggat; // Disimpan sebagai teks, format 'YYYY-MM-DD'.
  final String status; // Salah satu: belum_dikerjakan, dikerjakan, selesai.
  final String createdAt; // Waktu dibuat, ISO-8601.
  final String updatedAt; // Waktu terakhir diubah, ISO-8601.

  const Tugas({
    this.id,
    required this.mataKuliahId,
    required this.judul,
    this.deskripsi,
    required this.tenggat,
    this.status = 'belum_dikerjakan', // Nilai default jika tidak diisi.
    required this.createdAt,
    required this.updatedAt,
  });

  // Mengubah objek menjadi Map dengan key = nama kolom tabel `tugas`.
  // Catatan: field Dart `mataKuliahId` dipetakan ke kolom `mata_kuliah_id`.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'mata_kuliah_id': mataKuliahId,
      'judul': judul,
      'deskripsi': deskripsi,
      'tenggat': tenggat,
      'status': status,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  // Mengubah satu baris hasil query SQLite (Map) menjadi objek Tugas.
  factory Tugas.fromMap(Map<String, dynamic> map) {
    return Tugas(
      id: map['id'] as int?,
      mataKuliahId: map['mata_kuliah_id'] as int,
      judul: map['judul'] as String,
      deskripsi: map['deskripsi'] as String?,
      tenggat: map['tenggat'] as String,
      status: map['status'] as String,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  // Membuat SALINAN objek dengan beberapa field diganti.
  // Karena field bersifat final (tidak bisa diubah langsung),
  // perubahan dilakukan dengan membuat objek baru.
  // Catatan: parameter null berarti "pertahankan nilai lama",
  // jadi copyWith tidak bisa dipakai untuk mengosongkan deskripsi.
  Tugas copyWith({
    int? id,
    int? mataKuliahId,
    String? judul,
    String? deskripsi,
    String? tenggat,
    String? status,
    String? createdAt,
    String? updatedAt,
  }) {
    return Tugas(
      id: id ?? this.id,
      mataKuliahId: mataKuliahId ?? this.mataKuliahId,
      judul: judul ?? this.judul,
      deskripsi: deskripsi ?? this.deskripsi,
      tenggat: tenggat ?? this.tenggat,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // GETTER (properti turunan): dihitung saat diakses.
  // Tugas dianggap terlambat jika tanggal tenggat sudah lewat
  // DAN statusnya belum 'selesai'.
  bool get isTerlambat {
    // DateTime.parse mengubah teks tanggal menjadi objek DateTime.
    final tanggalTenggat = DateTime.parse(tenggat);
    final hariIni = DateTime.now();

    // Kita "buang" bagian jam/menit/detik dengan hanya mengambil
    // year, month, dan day. Tujuannya agar perbandingan adil:
    // tugas yang tenggatnya HARI INI tidak dianggap terlambat.
    final tenggatDate = DateTime(
      tanggalTenggat.year,
      tanggalTenggat.month,
      tanggalTenggat.day,
    );

    final today = DateTime(hariIni.year, hariIni.month, hariIni.day);

    // isBefore = apakah tanggal tenggat lebih awal dari hari ini?
    // `&&` = kedua syarat harus terpenuhi.
    // Tugas berstatus 'selesai' selalu false (tidak dianggap terlambat).
    return tenggatDate.isBefore(today) && status != 'selesai';
  }
}
