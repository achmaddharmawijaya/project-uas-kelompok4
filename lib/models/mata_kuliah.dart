class MataKuliah {
  final int? id;
  final String kode;
  final String nama;
  final String? dosen;
  final int semester;

  const MataKuliah({
    this.id,
    required this.kode,
    required this.nama,
    this.dosen,
    required this.semester,
  });

  // Mengubah objek MataKuliah menjadi Map untuk SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'kode': kode,
      'nama': nama,
      'dosen': dosen,
      'semester': semester,
    };
  }

  // Mengubah data Map dari SQLite menjadi objek MataKuliah.
  factory MataKuliah.fromMap(Map<String, dynamic> map) {
    return MataKuliah(
      id: map['id'] as int?,
      kode: map['kode'] as String,
      nama: map['nama'] as String,
      dosen: map['dosen'] as String?,
      semester: map['semester'] as int,
    );
  }
}