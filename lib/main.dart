// ============================================================================
// FILE: lib/main.dart
// TANGGUNG JAWAB: titik masuk (entry point) aplikasi Flutter.
//
// Di sini hanya dilakukan "bootstrap":
// 1. Inisialisasi binding Flutter.
// 2. Mendaftarkan ViewModel ke Provider (state management).
// 3. Menjalankan aplikasi.
//
// CATATAN: halaman placeholder di bawah hanyalah tampilan SEMENTARA
// agar aplikasi bisa dijalankan. Tampilan asli dikerjakan oleh rekan tim UI.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'viewmodels/mata_kuliah_viewmodel.dart';
import 'viewmodels/tugas_viewmodel.dart';

void main() {
  // Memastikan "mesin" Flutter siap sebelum plugin dipanggil
  // (mis. path_provider yang dipakai DatabaseHelper untuk mencari folder data).
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const AplikasiPengelolaTugas());
}

// Widget akar aplikasi.
class AplikasiPengelolaTugas extends StatelessWidget {
  const AplikasiPengelolaTugas({super.key});

  @override
  Widget build(BuildContext context) {
    // MultiProvider: mendaftarkan beberapa Provider sekaligus.
    // ChangeNotifierProvider akan membuat ViewModel dan otomatis
    // mendengarkan notifyListeners() dari ChangeNotifier.
    //
    // Nanti widget di bawahnya bisa memakai:
    //   context.read<MataKuliahViewModel>() -> memanggil aksi/method
    //   context.watch<TugasViewModel>()     -> membaca state + rebuild UI
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => MataKuliahViewModel()),
        ChangeNotifierProvider(create: (_) => TugasViewModel()),
      ],
      child: const MaterialApp(
        title: 'Pengelola Tugas Kuliah',
        // Halaman sementara; ganti dengan halaman asli dari tim UI.
        home: HalamanPlaceholder(),
      ),
    );
  }
}

// ----------------------------------------------------------------------------
// Tampilan SEMENTARA agar `flutter run` tidak error.
// Sengaja sangat minimal: tanpa tema, layout, atau navigasi khusus.
// Silakan rekan tim UI mengganti halaman ini dengan halaman aslinya.
// ----------------------------------------------------------------------------
class HalamanPlaceholder extends StatelessWidget {
  const HalamanPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Pengelola Tugas Kuliah')));
  }
}
