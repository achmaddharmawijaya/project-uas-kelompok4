// ============================================================================
// FILE: test/test_helper.dart
// TANGGUNG JAWAB: menyiapkan lingkungan database untuk test.
//
// Bukan file test (tidak berakhiran _test.dart), jadi tidak dijalankan
// langsung oleh `flutter test`; hanya di-import oleh file test lain.
// ============================================================================

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projek_uas/database/database_helper.dart';
import 'package:projek_uas/repositories/mata_kuliah_repository.dart';
import 'package:projek_uas/repositories/tugas_repository.dart';

class TestEnvironment {
  // Folder temporary unik per test (dibersihkan lagi di tearDown).
  late Directory temporaryDirectory;

  final MataKuliahRepository mataKuliahRepository = MataKuliahRepository();
  final TugasRepository tugasRepository = TugasRepository();

  // Channel bawaan plugin path_provider.
  static const MethodChannel _pathProviderChannel = MethodChannel(
    'plugins.flutter.io/path_provider',
  );

  TestDefaultBinaryMessenger get _messenger =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  // Dipanggil dari setUp() tiap file test.
  Future<void> setUp() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'pengelola_tugas_test_',
    );

    // Palsukan path_provider: database ditulis ke folder temporary ini,
    // bukan ke folder data aplikasi asli.
    _messenger.setMockMethodCallHandler(_pathProviderChannel, (call) async {
      return temporaryDirectory.path;
    });
  }

  // Dipanggil dari tearDown() tiap file test.
  Future<void> tearDown() async {
    // Tutup koneksi dulu supaya file database bisa dihapus.
    await DatabaseHelper.instance.close();

    // Lepas mock agar tidak memengaruhi test lain.
    _messenger.setMockMethodCallHandler(_pathProviderChannel, null);

    // Hapus folder temporary beserta isinya.
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  }
}
