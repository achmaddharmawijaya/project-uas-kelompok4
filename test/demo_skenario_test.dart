// ============================================================================
// FILE: test/demo_skenario_test.dart
// TANGGUNG JAWAB: menjalankan skenario demo secara utuh lewat UI:
//   1. tambah mata kuliah,
//   2. tambah tugas,
//   3. tandai tugas selesai,
//   4. hapus tugas.
//
// Data yang dipakai adalah data contoh FIKTIF (nama dosen, mata kuliah,
// dan tugas karangan). Hasil test ini menjadi bukti untuk tabel
// "Hasil Uji" di README.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:projek_uas/models/status_tugas.dart';
import 'package:projek_uas/screens/home_screen.dart';
import 'package:projek_uas/viewmodels/mata_kuliah_viewmodel.dart';
import 'package:projek_uas/viewmodels/tugas_viewmodel.dart';

import 'fakes.dart';

// Membangun aplikasi dengan repository palsu (tanpa database asli).
Widget _buatAplikasi(
  FakeMataKuliahRepository mataKuliah,
  FakeTugasRepository tugas,
) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (_) => MataKuliahViewModel(repository: mataKuliah),
      ),
      ChangeNotifierProvider(
        create: (_) => TugasViewModel(
          tugasRepository: tugas,
          mataKuliahRepository: mataKuliah,
        ),
      ),
    ],
    child: const MaterialApp(home: HomeScreen()),
  );
}

// Menunggu SnackBar selesai (timer 4 detik + animasi) agar tidak ada
// timer tertinggal saat test berakhir.
Future<void> _habiskanSnackBar(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Skenario demo: tambah mata kuliah, tambah tugas, tandai selesai, hapus',
    (tester) async {
      final mataKuliah = FakeMataKuliahRepository();
      final tugas = FakeTugasRepository();

      await tester.pumpWidget(_buatAplikasi(mataKuliah, tugas));
      await tester.pump();
      await tester.pump();

      // ============ 1. TAMBAH MATA KULIAH ============
      await tester.tap(find.text('Mata Kuliah'));
      await tester.pump();

      await tester.tap(find.byTooltip('Tambah mata kuliah'));
      await tester.pumpAndSettle();

      // Data contoh fiktif.
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Kode'),
        'IF101',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama'),
        'Pemrograman Mobile',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Dosen (opsional)'),
        'Bu Rina Kartika',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Semester'),
        '3',
      );

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      // Mata kuliah muncul di daftar dan tersimpan di "repository".
      expect(find.text('Pemrograman Mobile'), findsOneWidget);
      expect(mataKuliah.data, hasLength(1));
      await _habiskanSnackBar(tester);

      // ============ 2. TAMBAH TUGAS ============
      await tester.tap(find.text('Tugas'));
      await tester.pump();

      await tester.tap(find.byTooltip('Tambah tugas'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Judul'),
        'Latihan SQL',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Deskripsi (opsional)'),
        'Membuat query join antar tabel',
      );

      // Pilih mata kuliah dari dropdown.
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pemrograman Mobile').last);
      await tester.pumpAndSettle();

      // Pilih tenggat lewat date picker (pakai tanggal default = hari ini).
      await tester.tap(find.widgetWithText(TextFormField, 'Tenggat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      // Tugas muncul di daftar dan tersimpan.
      expect(find.text('Latihan SQL'), findsOneWidget);
      expect(tugas.data, hasLength(1));
      await _habiskanSnackBar(tester);

      // ============ 3. TANDAI TUGAS SELESAI ============
      await tester.tap(find.byTooltip('Tandai selesai'));
      await tester.pump();
      await tester.pump();

      // Status berubah menjadi selesai.
      expect(tugas.data.first.status, StatusTugas.selesai);
      expect(find.text('Selesai'), findsOneWidget);
      await _habiskanSnackBar(tester);

      // ============ 4. HAPUS TUGAS ============
      await tester.tap(find.byTooltip('Hapus tugas'));
      await tester.pumpAndSettle();

      // Konfirmasi di dialog.
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      // Tugas hilang dari daftar dan dari "repository".
      expect(tugas.data, isEmpty);
      expect(find.text('Belum ada tugas.'), findsOneWidget);
      await _habiskanSnackBar(tester);
    },
  );
}
