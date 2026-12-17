// ============================================================================
// FILE: test/viewmodel_test.dart
// TANGGUNG JAWAB: menguji ViewModel sebagai lapisan state:
// - state diperbarui (dan listener diberi tahu) setelah operasi repository,
// - error validasi menjadi pesan yang jelas, bukan crash,
// - ringkasan ikut tersegarkan setelah insert/update status,
// - filter status diterapkan.
//
// Catatan: test ini TIDAK menguji UI. Cukup memanggil method ViewModel
// seperti yang nantinya dilakukan tombol/form di UI.
// ============================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:projek_uas/models/mata_kuliah.dart';
import 'package:projek_uas/models/status_tugas.dart';
import 'package:projek_uas/models/tugas.dart';
import 'package:projek_uas/viewmodels/mata_kuliah_viewmodel.dart';
import 'package:projek_uas/viewmodels/tugas_viewmodel.dart';

import 'test_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final env = TestEnvironment();

  late MataKuliahViewModel mataKuliahVm;
  late TugasViewModel tugasVm;

  setUp(() async {
    await env.setUp();

    // Repository disuntikkan ke ViewModel -> yang diuji adalah
    // kode ViewModel, dengan database test yang bersih.
    mataKuliahVm = MataKuliahViewModel(repository: env.mataKuliahRepository);
    tugasVm = TugasViewModel(
      tugasRepository: env.tugasRepository,
      mataKuliahRepository: env.mataKuliahRepository,
    );
  });

  tearDown(env.tearDown);

  // Helper: tambah mata kuliah lewat ViewModel, kembalikan id-nya.
  Future<int> tambahMataKuliahLewatVm({String kode = 'IF300'}) async {
    final berhasil = await mataKuliahVm.tambah(
      MataKuliah(kode: kode, nama: 'Mata Kuliah $kode', semester: 4),
    );
    expect(berhasil, isTrue);
    return mataKuliahVm.daftarMataKuliah.first.id!;
  }

  // ---- MataKuliahViewModel ------------------------------------------------

  test('ViewModel mata kuliah memperbarui state setelah tambah', () async {
    // Listener meniru UI: berapa kali ia diberi tahu?
    var jumlahNotifikasi = 0;
    mataKuliahVm.addListener(() => jumlahNotifikasi++);

    final berhasil = await mataKuliahVm.tambah(
      const MataKuliah(kode: 'IF300', nama: 'Kecerdasan Buatan', semester: 5),
    );

    expect(berhasil, isTrue);
    expect(mataKuliahVm.pesanError, isNull);
    expect(mataKuliahVm.pesanSukses, 'Mata kuliah berhasil ditambahkan.');
    expect(mataKuliahVm.daftarMataKuliah, hasLength(1));
    expect(mataKuliahVm.isEmpty, isFalse);
    // Minimal 2: satu saat loading mulai, satu saat loading selesai.
    expect(jumlahNotifikasi, greaterThanOrEqualTo(2));
  });

  test('ViewModel menolak mata kuliah tidak valid', () async {
    final berhasil = await mataKuliahVm.tambah(
      const MataKuliah(kode: ' ', nama: '', semester: 0),
    );

    expect(berhasil, isFalse);
    // Validasi pertama yang gagal: kode kosong.
    expect(mataKuliahVm.pesanError, 'Kode mata kuliah wajib diisi.');
    expect(mataKuliahVm.daftarMataKuliah, isEmpty);
  });

  test('ViewModel menolak semester di luar rentang', () async {
    final berhasil = await mataKuliahVm.tambah(
      const MataKuliah(kode: 'IF399', nama: 'Semester Aneh', semester: 99),
    );

    expect(berhasil, isFalse);
    expect(mataKuliahVm.pesanError, contains('Semester'));
  });

  test('ViewModel menolak kode mata kuliah duplikat', () async {
    await tambahMataKuliahLewatVm(kode: 'IF301');

    final berhasil = await mataKuliahVm.tambah(
      const MataKuliah(kode: 'IF301', nama: 'Duplikat', semester: 2),
    );

    expect(berhasil, isFalse);
    expect(mataKuliahVm.pesanError, contains('sudah dipakai'));
    expect(mataKuliahVm.daftarMataKuliah, hasLength(1));
  });

  // ---- TugasViewModel ----------------------------------------------------

  test('ViewModel tugas memperbarui daftar dan ringkasan', () async {
    final mataKuliahId = await tambahMataKuliahLewatVm(kode: 'IF302');

    final berhasil = await tugasVm.tambah(
      Tugas(
        mataKuliahId: mataKuliahId,
        judul: 'Latihan SQL',
        tenggat: '2999-01-01',
        createdAt: '', // sengaja kosong -> ViewModel mengisi otomatis.
        updatedAt: '',
      ),
    );

    expect(berhasil, isTrue);
    expect(tugasVm.daftarTugas, hasLength(1));
    expect(tugasVm.ringkasan.total, 1);
    expect(tugasVm.ringkasan.belumDikerjakan, 1);
    // Timestamp diisi otomatis oleh ViewModel.
    expect(tugasVm.daftarTugas.first.createdAt, isNotEmpty);
    expect(tugasVm.daftarTugas.first.updatedAt, isNotEmpty);
  });

  test('ViewModel tugas menolak mata kuliah yang tidak ada', () async {
    final berhasil = await tugasVm.tambah(
      Tugas(
        mataKuliahId: 9999, // id yang tidak ada di database.
        judul: 'Tugas tanpa induk',
        tenggat: '2999-01-01',
        createdAt: '',
        updatedAt: '',
      ),
    );

    expect(berhasil, isFalse);
    expect(tugasVm.pesanError, contains('tidak ditemukan'));
    expect(tugasVm.daftarTugas, isEmpty);
  });

  test('ViewModel tugas menolak tenggat yang bukan tanggal valid', () async {
    final mataKuliahId = await tambahMataKuliahLewatVm(kode: 'IF305');

    final berhasil = await tugasVm.tambah(
      Tugas(
        mataKuliahId: mataKuliahId,
        judul: 'Tenggat ngawur',
        tenggat: '2026-02-30', // tanggal tidak ada -> harus ditolak.
        createdAt: '',
        updatedAt: '',
      ),
    );

    expect(berhasil, isFalse);
    expect(tugasVm.pesanError, contains('Tenggat'));
  });

  test('ViewModel memperbarui ringkasan setelah status diubah', () async {
    final mataKuliahId = await tambahMataKuliahLewatVm(kode: 'IF303');

    await tugasVm.tambah(
      Tugas(
        mataKuliahId: mataKuliahId,
        judul: 'Presentasi',
        tenggat: '2999-02-01',
        createdAt: '',
        updatedAt: '',
      ),
    );

    final tugasId = tugasVm.daftarTugas.first.id!;

    final berhasil = await tugasVm.ubahStatus(tugasId, StatusTugas.selesai);

    expect(berhasil, isTrue);
    expect(tugasVm.ringkasan.selesai, 1);
    expect(tugasVm.ringkasan.belumDikerjakan, 0);
  });

  test('ViewModel menerapkan filter status', () async {
    final mataKuliahId = await tambahMataKuliahLewatVm(kode: 'IF304');

    await tugasVm.tambah(
      Tugas(
        mataKuliahId: mataKuliahId,
        judul: 'Tugas A',
        tenggat: '2999-03-01',
        createdAt: '',
        updatedAt: '',
      ),
    );
    await tugasVm.tambah(
      Tugas(
        mataKuliahId: mataKuliahId,
        judul: 'Tugas B',
        tenggat: '2999-03-02',
        createdAt: '',
        updatedAt: '',
      ),
    );

    final idTugasB = tugasVm.daftarTugas
        .firstWhere((t) => t.judul == 'Tugas B')
        .id!;
    await tugasVm.ubahStatus(idTugasB, StatusTugas.selesai);

    await tugasVm.filterByStatus(StatusTugas.selesai);

    expect(tugasVm.daftarTugas, hasLength(1));
    expect(tugasVm.daftarTugas.first.judul, 'Tugas B');
    expect(tugasVm.filterStatus, StatusTugas.selesai);
  });
}
