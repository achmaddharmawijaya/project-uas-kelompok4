// ============================================================================
// FILE: test/fakes.dart
// TANGGUNG JAWAB: repository palsu (in-memory) untuk widget test.
//
// Kenapa? Widget test dengan database asli rentan gagal karena I/O nyata dan
// timer. Dengan data di List biasa, test menjadi DETERMINISTIK:
// tanpa database, tanpa I/O, tanpa timer.
//
// File ini bukan file test (tidak berakhiran _test.dart),
// jadi hanya di-import oleh file test lain.
// ============================================================================

import 'package:projek_uas/models/mata_kuliah.dart';
import 'package:projek_uas/models/ringkasan_tugas.dart';
import 'package:projek_uas/models/status_tugas.dart';
import 'package:projek_uas/models/tugas.dart';
import 'package:projek_uas/repositories/mata_kuliah_repository.dart';
import 'package:projek_uas/repositories/tugas_repository.dart';

// Repository mata kuliah palsu: semua data disimpan di List.
class FakeMataKuliahRepository extends MataKuliahRepository {
  FakeMataKuliahRepository({List<MataKuliah> dataAwal = const []})
    : data = List.of(dataAwal);

  final List<MataKuliah> data;

  @override
  Future<List<MataKuliah>> getAll() async => List.of(data);

  @override
  Future<MataKuliah?> getById(int id) async {
    for (final mataKuliah in data) {
      if (mataKuliah.id == id) {
        return mataKuliah;
      }
    }
    return null;
  }

  @override
  Future<MataKuliah?> getByKode(String kode) async {
    for (final mataKuliah in data) {
      if (mataKuliah.kode == kode) {
        return mataKuliah;
      }
    }
    return null;
  }

  @override
  Future<int> insert(MataKuliah mataKuliah) async {
    final id = _idBerikutnya();
    data.add(
      MataKuliah(
        id: id,
        kode: mataKuliah.kode,
        nama: mataKuliah.nama,
        dosen: mataKuliah.dosen,
        semester: mataKuliah.semester,
      ),
    );
    return id;
  }

  // Meniru AUTOINCREMENT: id = id terbesar + 1.
  int _idBerikutnya() {
    var idTerbesar = 0;
    for (final mataKuliah in data) {
      final id = mataKuliah.id ?? 0;
      if (id > idTerbesar) {
        idTerbesar = id;
      }
    }
    return idTerbesar + 1;
  }
}

// Repository tugas palsu: semua data disimpan di List.
class FakeTugasRepository extends TugasRepository {
  FakeTugasRepository({List<Tugas> dataAwal = const []})
    : data = List.of(dataAwal);

  final List<Tugas> data;

  @override
  Future<List<Tugas>> getFiltered({int? mataKuliahId, String? status}) async {
    return data
        .where(
          (tugas) =>
              (mataKuliahId == null || tugas.mataKuliahId == mataKuliahId) &&
              (status == null || tugas.status == status),
        )
        .toList();
  }

  @override
  Future<RingkasanTugas> getRingkasan() async {
    return RingkasanTugas(
      total: data.length,
      belumDikerjakan: data
          .where((t) => t.status == StatusTugas.belumDikerjakan)
          .length,
      dikerjakan: data.where((t) => t.status == StatusTugas.dikerjakan).length,
      selesai: data.where((t) => t.status == StatusTugas.selesai).length,
      terlambat: data.where((t) => t.isTerlambat).length,
    );
  }

  @override
  Future<int> updateStatus(int id, String status) async {
    final index = data.indexWhere((tugas) => tugas.id == id);
    if (index == -1) return 0;

    data[index] = data[index].copyWith(status: status);
    return 1;
  }

  @override
  Future<int> insert(Tugas tugas) async {
    final id = _idBerikutnya();
    data.add(tugas.copyWith(id: id));
    return id;
  }

  @override
  Future<int> delete(int id) async {
    final jumlahSebelum = data.length;
    data.removeWhere((tugas) => tugas.id == id);
    return jumlahSebelum - data.length;
  }

  // Meniru AUTOINCREMENT: id = id terbesar + 1.
  int _idBerikutnya() {
    var idTerbesar = 0;
    for (final tugas in data) {
      final id = tugas.id ?? 0;
      if (id > idTerbesar) {
        idTerbesar = id;
      }
    }
    return idTerbesar + 1;
  }
}
