class Tugas {
  final int? id;
  final int mataKuliahId;
  final String judul;
  final String? deskripsi;
  final String tenggat;
  final String status;
  final String createdAt;
  final String updatedAt;

  const Tugas({
    this.id,
    required this.mataKuliahId,
    required this.judul,
    this.deskripsi,
    required this.tenggat,
    this.status = 'belum_dikerjakan',
    required this.createdAt,
    required this.updatedAt,
  });

  // Mengubah objek Tugas menjadi Map untuk SQLite.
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

  // Mengubah data Map dari SQLite menjadi objek Tugas.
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

  // Memeriksa apakah tugas sudah melewati tenggat
  // dan belum diselesaikan.
  bool get isTerlambat {
    final tanggalTenggat = DateTime.parse(tenggat);
    final hariIni = DateTime.now();

    final tenggatDate = DateTime(
      tanggalTenggat.year,
      tanggalTenggat.month,
      tanggalTenggat.day,
    );

    final today = DateTime(
      hariIni.year,
      hariIni.month,
      hariIni.day,
    );

    return tenggatDate.isBefore(today) && status != 'selesai';
  }
}