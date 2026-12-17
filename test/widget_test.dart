// ============================================================================
// FILE: test/widget_test.dart
// TANGGUNG JAWAB: widget test deterministik untuk alur UI:
// - aplikasi tampil tanpa error,
// - tugas bisa ditandai selesai dari kartu tugas.
//
// Test ini memakai repository PALSU (data in-memory), bukan database asli,
// sehingga tidak ada I/O nyata, tidak ada timer, dan hasilnya selalu sama.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:projek_uas/models/mata_kuliah.dart';
import 'package:projek_uas/models/ringkasan_tugas.dart';
import 'package:projek_uas/models/status_tugas.dart';
import 'package:projek_uas/models/tugas.dart';
import 'package:projek_uas/repositories/mata_kuliah_repository.dart';
import 'package:projek_uas/repositories/tugas_repository.dart';
import 'package:projek_uas/screens/home_screen.dart';
import 'package:projek_uas/viewmodels/mata_kuliah_viewmodel.dart';
import 'package:projek_uas/viewmodels/tugas_viewmodel.dart';

void main() {
  testWidgets('Tugas bisa ditandai selesai dari kartu tugas', (tester) async {
    final fakeMataKuliah = _FakeMataKuliahRepository();
    final fakeTugas = _FakeTugasRepository();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => MataKuliahViewModel(repository: fakeMataKuliah),
          ),
          ChangeNotifierProvider(
            create: (_) => TugasViewModel(
              tugasRepository: fakeTugas,
              mataKuliahRepository: fakeMataKuliah,
            ),
          ),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );

    // Beberapa frame untuk menyelesaikan pemuatan data awal (async).
    await tester.pump();
    await tester.pump();

    // Pindah ke tab Tugas (di sini kartu tugas langsung terlihat).
    await tester.tap(find.text('Tugas'));
    await tester.pump();

    // Halaman Tugas menampilkan tugas dari repository palsu.
    expect(find.text('Latihan SQL'), findsOneWidget);

    // Ketuk tombol "tandai selesai" (dikenali dari tooltip-nya).
    await tester.tap(find.byTooltip('Tandai selesai'));
    await tester.pump();
    await tester.pump();

    // Status benar-benar berubah di repository.
    expect(fakeTugas.data.first.status, StatusTugas.selesai);
    // Tombol berubah menjadi "batalkan selesai".
    expect(find.byTooltip('Batalkan selesai'), findsOneWidget);

    // Habiskan timer SnackBar agar tidak ada timer tertinggal saat test selesai.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}

// ----------------------------------------------------------------------------
// Repository palsu: data disimpan di List biasa, tanpa SQLite.
// Hanya method yang dipakai UI yang di-override.
// ----------------------------------------------------------------------------

class _FakeMataKuliahRepository extends MataKuliahRepository {
  final List<MataKuliah> data = [
    const MataKuliah(
      id: 1,
      kode: 'IF101',
      nama: 'Pemrograman Mobile',
      semester: 3,
    ),
  ];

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
}

class _FakeTugasRepository extends TugasRepository {
  final List<Tugas> data = [
    Tugas(
      id: 1,
      mataKuliahId: 1,
      judul: 'Latihan SQL',
      tenggat: '2999-01-01',
      status: StatusTugas.belumDikerjakan,
      createdAt: '2026-01-01T00:00:00.000',
      updatedAt: '2026-01-01T00:00:00.000',
    ),
  ];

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
}
