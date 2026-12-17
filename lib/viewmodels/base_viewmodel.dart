// ============================================================================
// FILE: lib/viewmodels/base_viewmodel.dart
// TANGGUNG JAWAB: menyediakan STATE dan alur operasi yang sama untuk semua
// ViewModel, agar kode penanganan loading/error tidak ditulis berulang.
//
// Konsep:
// - ChangeNotifier (dari Flutter) menyimpan daftar "pendengar" (listener).
// - notifyListeners() memberi tahu UI bahwa state berubah -> UI rebuild.
// - Dengan package `provider`, UI cukup memakai ChangeNotifierProvider.
//   (Bagian UI dikerjakan oleh rekan tim, bukan di sini.)
// ============================================================================

import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../exceptions/validation_exception.dart';

abstract class BaseViewModel extends ChangeNotifier {
  bool _isLoading = false;
  String? _pesanError;
  String? _pesanSukses;

  // ---- State yang bisa dibaca UI -------------------------------------------
  bool get isLoading => _isLoading;

  // Null = tidak ada error.
  String? get pesanError => _pesanError;

  // Null = tidak ada operasi sukses terakhir.
  String? get pesanSukses => _pesanSukses;

  // Menandakan sedang ada proses berjalan atau tidak.
  bool get sedangMemproses => _isLoading;

  // Menjalankan satu operasi dengan alur standar:
  // 1. set loading + bersihkan pesan lama, lalu beri tahu UI;
  // 2. jalankan `aksi` (bisa berisi validasi + akses repository);
  // 3. simpan pesan sukses atau ubah exception menjadi pesan error;
  // 4. matikan loading dan beri tahu UI (di blok finally, selalu jalan).
  //
  // Return true jika operasi berhasil, false jika gagal.
  Future<bool> jalankanOperasi(
    Future<void> Function() aksi, {
    String? pesanSukses,
  }) async {
    _isLoading = true;
    _pesanError = null;
    _pesanSukses = null;
    notifyListeners();

    try {
      await aksi();
      _pesanSukses = pesanSukses;
      return true;
    } on ValidationException catch (e) {
      // Error aturan bisnis -> pesan sudah ramah pengguna.
      _pesanError = e.message;
      return false;
    } on DatabaseException catch (e) {
      // Error database -> diterjemahkan oleh masing-masing ViewModel.
      _pesanError = terjemahkanErrorDatabase(e);
      return false;
    } catch (e) {
      // Error tak terduga -> tetap ditampilkan, jangan ditelan diam-diam.
      _pesanError = 'Terjadi kesalahan: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Menerjemahkan error database menjadi pesan yang mudah dipahami.
  // Subclass boleh meng-override sesuai konteks tabelnya.
  String terjemahkanErrorDatabase(DatabaseException e) {
    return 'Terjadi kesalahan pada database: $e';
  }

  // Mengosongkan pesan sukses/error (mis. saat UI pindah halaman).
  void bersihkanPesan() {
    _pesanSukses = null;
    _pesanError = null;
    notifyListeners();
  }
}
