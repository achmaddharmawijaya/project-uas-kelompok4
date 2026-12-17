import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projek_uas/database/database_helper.dart';
import 'package:projek_uas/models/mata_kuliah.dart';
import 'package:projek_uas/models/tugas.dart';
import 'package:projek_uas/repositories/mata_kuliah_repository.dart';
import 'package:projek_uas/repositories/tugas_repository.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final pathProviderChannel =
      const MethodChannel('plugins.flutter.io/path_provider');
    
  final messenger =
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Directory temporaryDirectory;
  late MataKuliahRepository mataKuliahRepository;
  late TugasRepository tugasRepository;

  setUp(() async {
    temporaryDirectory =
        await Directory.systemTemp.createTemp('pengelola_tugas_test_');

    messenger.setMockMethodCallHandler(
      pathProviderChannel,
      (call) async {
        return temporaryDirectory.path;
      },
    );

    mataKuliahRepository = MataKuliahRepository();
    tugasRepository = TugasRepository();
  });

  tearDown(() async {
    await DatabaseHelper.instance.close();

    messenger.setMockMethodCallHandler(
      pathProviderChannel,
      null,
    );

    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  test('Menambahkan dan membaca mata kuliah', () async {
    final mataKuliah = MataKuliah(
      kode: 'IF101',
      nama: 'Pemrograman Mobile',
      dosen: 'Bapak Andi',
      semester: 3,
    );

    final id = await mataKuliahRepository.insert(mataKuliah);
    final hasil = await mataKuliahRepository.getById(id);

    expect(hasil, isNotNull);
    expect(hasil!.kode, 'IF101');
    expect(hasil.nama, 'Pemrograman Mobile');
  });

  test('Tugas terhubung dengan mata kuliah dan membatasi penghapusan', () async {
    final mataKuliahId = await mataKuliahRepository.insert(
      const MataKuliah(
        kode: 'IF102',
        nama: 'Basis Data',
        semester: 3,
      ),
    );

    final sekarang = DateTime.now().toIso8601String();

    final tugasId = await tugasRepository.insert(
      Tugas(
        mataKuliahId: mataKuliahId,
        judul: 'Membuat ERD',
        tenggat: '2027-01-10',
        createdAt: sekarang,
        updatedAt: sekarang,
      ),
    );

    final hasilTugas = await tugasRepository.getById(tugasId);

    expect(hasilTugas, isNotNull);
    expect(hasilTugas!.mataKuliahId, mataKuliahId);

    expect(
      () => mataKuliahRepository.delete(mataKuliahId),
      throwsA(isA<DatabaseException>()),
    );
  });


test('Mengubah dan menghapus mata kuliah', () async {
  final id = await mataKuliahRepository.insert(
    const MataKuliah(
      kode: 'IF103',
      nama: 'Pemrograman Dasar',
      semester: 1,
    ),
  );

  final jumlahDiubah = await mataKuliahRepository.update(
    MataKuliah(
      id: id,
      kode: 'IF103',
      nama: 'Pemrograman Lanjut',
      semester: 2,
    ),
  );

  expect(jumlahDiubah, 1);

  final hasil = await mataKuliahRepository.getById(id);
  expect(hasil!.nama, 'Pemrograman Lanjut');
  expect(hasil.semester, 2);

  final jumlahDihapus = await mataKuliahRepository.delete(id);
  expect(jumlahDihapus, 1);

  final dataSetelahHapus = await mataKuliahRepository.getById(id);
  expect(dataSetelahHapus, isNull);
});

test('Mengubah status tugas', () async {
  final mataKuliahId = await mataKuliahRepository.insert(
    const MataKuliah(
      kode: 'IF104',
      nama: 'Pengujian Perangkat Lunak',
      semester: 4,
    ),
  );

  final sekarang = DateTime.now().toIso8601String();

  final tugasId = await tugasRepository.insert(
    Tugas(
      mataKuliahId: mataKuliahId,
      judul: 'Membuat Unit Test',
      tenggat: '2027-01-20',
      createdAt: sekarang,
      updatedAt: sekarang,
    ),
  );

  final jumlahDiubah = await tugasRepository.updateStatus(
    tugasId,
    'selesai',
  );

  expect(jumlahDiubah, 1);

  final hasil = await tugasRepository.getById(tugasId);
  expect(hasil!.status, 'selesai');
});

}
