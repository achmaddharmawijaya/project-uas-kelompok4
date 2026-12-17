// ============================================================================
// FILE: test/widget_test.dart
// TANGGUNG JAWAB: widget test deterministik untuk aksi pada kartu tugas:
// menandai tugas selesai dari UI (tanpa database asli).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:projek_uas/models/mata_kuliah.dart';
import 'package:projek_uas/models/status_tugas.dart';
import 'package:projek_uas/models/tugas.dart';
import 'package:projek_uas/screens/home_screen.dart';
import 'package:projek_uas/viewmodels/mata_kuliah_viewmodel.dart';
import 'package:projek_uas/viewmodels/tugas_viewmodel.dart';

import 'fakes.dart';

void main() {
  testWidgets('Tugas bisa ditandai selesai dari kartu tugas', (tester) async {
    final fakeMataKuliah = FakeMataKuliahRepository(
      dataAwal: const [
        MataKuliah(
          id: 1,
          kode: 'IF101',
          nama: 'Pemrograman Mobile',
          semester: 3,
        ),
      ],
    );

    final fakeTugas = FakeTugasRepository(
      dataAwal: [
        Tugas(
          id: 1,
          mataKuliahId: 1,
          judul: 'Latihan SQL',
          tenggat: '2999-01-01',
          status: StatusTugas.belumDikerjakan,
          createdAt: '2026-01-01T00:00:00.000',
          updatedAt: '2026-01-01T00:00:00.000',
        ),
      ],
    );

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
