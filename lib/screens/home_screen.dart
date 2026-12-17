import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/mata_kuliah.dart';
import '../models/status_tugas.dart';
import '../models/tugas.dart';
import '../viewmodels/tugas_viewmodel.dart';
import '../viewmodels/mata_kuliah_viewmodel.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int halamanAktif = 0;

  @override
  void initState() {
    super.initState();

    // Muat data SETELAH frame pertama selesai dibangun.
    // Jika dipanggil langsung di initState, notifyListeners() dari ViewModel
    // terjadi saat widget masih dalam proses build -> error
    // "setState() or markNeedsBuild() called during build".
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<TugasViewModel>().muatSemua();
      context.read<MataKuliahViewModel>().muatSemua();
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> halaman = [
      BerandaPage(
        onLihatSemua: () {
          setState(() {
            halamanAktif = 1;
          });
        },
      ),
      const TugasPage(),
      const MataKuliahPage(),
    ];

    return Scaffold(
      body: SafeArea(child: halaman[halamanAktif]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: halamanAktif,
        onTap: (index) {
          setState(() {
            halamanAktif = index;
          });
        },
        selectedItemColor: const Color(0xFF42658A),
        unselectedItemColor: Colors.grey,
        backgroundColor: Colors.white,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment_outlined),
            activeIcon: Icon(Icons.assignment),
            label: 'Tugas',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.book_outlined),
            activeIcon: Icon(Icons.book),
            label: 'Mata Kuliah',
          ),
        ],
      ),
    );
  }
}

// =====================================================
// HALAMAN BERANDA
// =====================================================

class BerandaPage extends StatelessWidget {
  final VoidCallback onLihatSemua;

  const BerandaPage({super.key, required this.onLihatSemua});

  @override
  Widget build(BuildContext context) {
    return Consumer<TugasViewModel>(
      builder: (context, viewModel, child) {
        final ringkasan = viewModel.ringkasan;

        return RefreshIndicator(
          onRefresh: () => viewModel.muatSemua(),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Pengelola Tugas Kuliah',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF263445),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Kelola tugas kuliahmu dengan lebih mudah.',
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
              ),

              const SizedBox(height: 25),

              // KARTU TOTAL TUGAS
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1F8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Tugas',
                      style: TextStyle(fontSize: 15, color: Color(0xFF42658A)),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${ringkasan.total}',
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF263445),
                      ),
                    ),
                    const Text(
                      'Tugas yang tersimpan',
                      style: TextStyle(color: Color(0xFF526477)),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              const Text(
                'Ringkasan Tugas',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF263445),
                ),
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      judul: 'Belum Dikerjakan',
                      jumlah: ringkasan.belumDikerjakan,
                      warna: Colors.orange,
                      ikon: Icons.pending_actions,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      judul: 'Dikerjakan',
                      jumlah: ringkasan.dikerjakan,
                      warna: Colors.blue,
                      ikon: Icons.edit_note,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      judul: 'Selesai',
                      jumlah: ringkasan.selesai,
                      warna: Colors.green,
                      ikon: Icons.check_circle_outline,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      judul: 'Terlambat',
                      jumlah: ringkasan.terlambat,
                      warna: Colors.red,
                      ikon: Icons.warning_amber,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 25),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Daftar Tugas',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF263445),
                    ),
                  ),
                  TextButton(
                    onPressed: onLihatSemua,
                    child: const Text('Lihat Semua'),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              if (viewModel.isLoading && viewModel.daftarTugas.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (viewModel.pesanError != null)
                Text(viewModel.pesanError!)
              else if (viewModel.daftarTugas.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('Belum ada tugas yang ditambahkan.'),
                  ),
                )
              else
                ...viewModel.daftarTugas
                    .take(5)
                    .map(
                      (tugas) => _TugasCard(
                        tugas: tugas,
                        onToggleSelesai: () =>
                            _tandaiStatusTugas(context, tugas),
                        onHapus: () => _hapusTugas(context, tugas),
                      ),
                    ),
            ],
          ),
        );
      },
    );
  }
}

// =====================================================
// KARTU STATISTIK
// =====================================================

class _StatCard extends StatelessWidget {
  final String judul;
  final int jumlah;
  final Color warna;
  final IconData ikon;

  const _StatCard({
    required this.judul,
    required this.jumlah,
    required this.warna,
    required this.ikon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, color: warna, size: 24),
          const SizedBox(height: 12),
          Text(
            '$jumlah',
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: Color(0xFF263445),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            judul,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// KARTU TUGAS
// =====================================================

class _TugasCard extends StatelessWidget {
  final Tugas tugas;

  // Aksi opsional: kalau null, tombolnya tidak ditampilkan.
  final VoidCallback? onToggleSelesai;
  final VoidCallback? onHapus;

  const _TugasCard({required this.tugas, this.onToggleSelesai, this.onHapus});

  String namaStatus(String status) {
    switch (status) {
      case 'belum_dikerjakan':
        return 'Belum Dikerjakan';
      case 'dikerjakan':
        return 'Dikerjakan';
      case 'selesai':
        return 'Selesai';
      default:
        return status;
    }
  }

  Color warnaStatus(String status) {
    switch (status) {
      case 'belum_dikerjakan':
        return Colors.orange;
      case 'dikerjakan':
        return Colors.blue;
      case 'selesai':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  tugas.judul,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF263445),
                  ),
                ),
              ),
              // Tombol tandai selesai / batalkan selesai.
              if (onToggleSelesai != null)
                IconButton(
                  onPressed: onToggleSelesai,
                  tooltip: tugas.status == StatusTugas.selesai
                      ? 'Batalkan selesai'
                      : 'Tandai selesai',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: Icon(
                    tugas.status == StatusTugas.selesai
                        ? Icons.check_circle
                        : Icons.check_circle_outline,
                    size: 20,
                    color: tugas.status == StatusTugas.selesai
                        ? Colors.green
                        : Colors.grey,
                  ),
                ),
              // Tombol hapus tugas.
              if (onHapus != null) ...[
                const SizedBox(width: 12),
                IconButton(
                  onPressed: onHapus,
                  tooltip: 'Hapus tugas',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 20,
                    color: Colors.red,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: Colors.grey,
              ),
              const SizedBox(width: 6),
              Text(
                'Tenggat: ${tugas.tenggat}',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: warnaStatus(tugas.status).withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              namaStatus(tugas.status),
              style: TextStyle(
                color: warnaStatus(tugas.status),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// HALAMAN DAFTAR TUGAS
// =====================================================

class TugasPage extends StatelessWidget {
  const TugasPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<TugasViewModel>(
      builder: (context, viewModel, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 25, 20, 15),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Daftar Tugas',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF263445),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _bukaFormTambahTugas(context),
                    tooltip: 'Tambah tugas',
                    icon: const Icon(
                      Icons.add_circle,
                      color: Color(0xFF42658A),
                      size: 28,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildDaftarTugas(context, viewModel)),
          ],
        );
      },
    );
  }

  // Menentukan tampilan daftar sesuai state ViewModel:
  // loading, error, kosong, atau berisi data.
  Widget _buildDaftarTugas(BuildContext context, TugasViewModel viewModel) {
    if (viewModel.isLoading && viewModel.daftarTugas.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.pesanError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(viewModel.pesanError!, textAlign: TextAlign.center),
        ),
      );
    }

    if (viewModel.daftarTugas.isEmpty) {
      return const Center(child: Text('Belum ada tugas.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: viewModel.daftarTugas.length,
      itemBuilder: (context, index) {
        final tugas = viewModel.daftarTugas[index];
        return _TugasCard(
          tugas: tugas,
          onToggleSelesai: () => _tandaiStatusTugas(context, tugas),
          onHapus: () => _hapusTugas(context, tugas),
        );
      },
    );
  }
}

// =====================================================
// HALAMAN MATA KULIAH
// =====================================================

class MataKuliahPage extends StatelessWidget {
  const MataKuliahPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<MataKuliahViewModel>(
      builder: (context, viewModel, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 25, 20, 15),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Mata Kuliah',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF263445),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _bukaFormTambahMataKuliah(context),
                    tooltip: 'Tambah mata kuliah',
                    icon: const Icon(
                      Icons.add_circle,
                      color: Color(0xFF42658A),
                      size: 28,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildDaftarMataKuliah(context, viewModel)),
          ],
        );
      },
    );
  }

  // Menentukan tampilan daftar sesuai state ViewModel:
  // loading, error, kosong, atau berisi data.
  Widget _buildDaftarMataKuliah(
    BuildContext context,
    MataKuliahViewModel viewModel,
  ) {
    if (viewModel.isLoading && viewModel.daftarMataKuliah.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.pesanError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(viewModel.pesanError!, textAlign: TextAlign.center),
        ),
      );
    }

    if (viewModel.daftarMataKuliah.isEmpty) {
      return const Center(child: Text('Belum ada mata kuliah.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: viewModel.daftarMataKuliah.length,
      itemBuilder: (context, index) {
        final mataKuliah = viewModel.daftarMataKuliah[index];

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Colors.grey.shade200),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mataKuliah.nama,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Color(0xFF263445),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('Kode: ${mataKuliah.kode}'),
                    Text('Semester: ${mataKuliah.semester}'),
                    if (mataKuliah.dosen != null &&
                        mataKuliah.dosen!.isNotEmpty)
                      Text('Dosen: ${mataKuliah.dosen}'),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _hapusMataKuliah(context, mataKuliah),
                tooltip: 'Hapus mata kuliah',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(
                  Icons.delete_outline,
                  size: 20,
                  color: Colors.red,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// =====================================================
// AKSI BERSAMA (dipakai Beranda, halaman Tugas, dan Mata Kuliah)
// =====================================================

// Menandai tugas selesai; jika sudah selesai, dikembalikan ke belum dikerjakan.
Future<void> _tandaiStatusTugas(BuildContext context, Tugas tugas) async {
  final id = tugas.id;
  if (id == null) return;

  final viewModel = context.read<TugasViewModel>();
  final statusBaru = tugas.status == StatusTugas.selesai
      ? StatusTugas.belumDikerjakan
      : StatusTugas.selesai;

  final berhasil = await viewModel.ubahStatus(id, statusBaru);
  if (!context.mounted) return;

  final pesan = berhasil
      ? (statusBaru == StatusTugas.selesai
            ? 'Tugas ditandai selesai.'
            : 'Tugas dikembalikan ke belum dikerjakan.')
      : (viewModel.pesanError ?? 'Gagal mengubah status tugas.');

  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
}

// Minta konfirmasi, lalu hapus tugas.
Future<void> _hapusTugas(BuildContext context, Tugas tugas) async {
  final id = tugas.id;
  if (id == null) return;

  final yakin = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Hapus Tugas'),
      content: Text('Yakin ingin menghapus "${tugas.judul}"?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );

  if (yakin != true || !context.mounted) return;

  final viewModel = context.read<TugasViewModel>();
  final berhasil = await viewModel.hapus(id);
  if (!context.mounted) return;

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        berhasil
            ? 'Tugas dihapus.'
            : (viewModel.pesanError ?? 'Gagal menghapus tugas.'),
      ),
    ),
  );
}

// Minta konfirmasi, lalu hapus mata kuliah.
Future<void> _hapusMataKuliah(
  BuildContext context,
  MataKuliah mataKuliah,
) async {
  final id = mataKuliah.id;
  if (id == null) return;

  final yakin = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Hapus Mata Kuliah'),
      content: Text('Yakin ingin menghapus "${mataKuliah.nama}"?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );

  if (yakin != true || !context.mounted) return;

  final viewModel = context.read<MataKuliahViewModel>();
  final berhasil = await viewModel.hapus(id);
  if (!context.mounted) return;

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        berhasil
            ? 'Mata kuliah dihapus.'
            : (viewModel.pesanError ?? 'Gagal menghapus mata kuliah.'),
      ),
    ),
  );
}

// Membuka form tambah tugas.
Future<void> _bukaFormTambahTugas(BuildContext context) async {
  final berhasil = await showDialog<bool>(
    context: context,
    builder: (_) => const _FormTugasDialog(),
  );

  if (berhasil != true || !context.mounted) return;

  ScaffoldMessenger.of(
    context,
  ).showSnackBar(const SnackBar(content: Text('Tugas berhasil ditambahkan.')));
}

// Membuka form tambah mata kuliah.
Future<void> _bukaFormTambahMataKuliah(BuildContext context) async {
  final berhasil = await showDialog<bool>(
    context: context,
    builder: (_) => const _FormMataKuliahDialog(),
  );

  if (berhasil != true || !context.mounted) return;

  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Mata kuliah berhasil ditambahkan.')),
  );
}

// Mengubah DateTime menjadi teks 'YYYY-MM-DD' (format kolom tenggat).
String _formatTanggal(DateTime tanggal) {
  return '${tanggal.year.toString().padLeft(4, '0')}-'
      '${tanggal.month.toString().padLeft(2, '0')}-'
      '${tanggal.day.toString().padLeft(2, '0')}';
}

// =====================================================
// FORM TAMBAH TUGAS
// =====================================================

class _FormTugasDialog extends StatefulWidget {
  const _FormTugasDialog();

  @override
  State<_FormTugasDialog> createState() => _FormTugasDialogState();
}

class _FormTugasDialogState extends State<_FormTugasDialog> {
  final _formKey = GlobalKey<FormState>();
  final _judulController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _tenggatController = TextEditingController();

  int? _mataKuliahId;
  DateTime? _tenggat;
  bool _menyimpan = false;
  String? _pesanError;

  @override
  void dispose() {
    _judulController.dispose();
    _deskripsiController.dispose();
    _tenggatController.dispose();
    super.dispose();
  }

  Future<void> _pilihTenggat() async {
    final sekarang = DateTime.now();
    final hasil = await showDatePicker(
      context: context,
      initialDate: _tenggat ?? sekarang,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (hasil == null) return;

    setState(() {
      _tenggat = hasil;
      _tenggatController.text = _formatTanggal(hasil);
    });
  }

  Future<void> _simpan() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final mataKuliahId = _mataKuliahId;
    final tenggat = _tenggat;

    if (mataKuliahId == null) {
      setState(() => _pesanError = 'Pilih mata kuliah terlebih dahulu.');
      return;
    }

    if (tenggat == null) {
      setState(() => _pesanError = 'Pilih tenggat tugas terlebih dahulu.');
      return;
    }

    setState(() {
      _menyimpan = true;
      _pesanError = null;
    });

    final deskripsi = _deskripsiController.text.trim();
    final viewModel = context.read<TugasViewModel>();

    final berhasil = await viewModel.tambah(
      Tugas(
        mataKuliahId: mataKuliahId,
        judul: _judulController.text.trim(),
        deskripsi: deskripsi.isEmpty ? null : deskripsi,
        tenggat: _formatTanggal(tenggat),
        // Timestamp diisi otomatis oleh TugasViewModel.
        createdAt: '',
        updatedAt: '',
      ),
    );

    if (!mounted) return;

    if (berhasil) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _menyimpan = false;
        _pesanError = viewModel.pesanError ?? 'Gagal menyimpan tugas.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // watch -> dropdown ikut ter-update jika daftar mata kuliah berubah.
    final daftarMataKuliah = context
        .watch<MataKuliahViewModel>()
        .daftarMataKuliah;

    return AlertDialog(
      title: const Text('Tambah Tugas'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (daftarMataKuliah.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Belum ada mata kuliah. Tambahkan mata kuliah terlebih dahulu.',
                  ),
                )
              else
                DropdownButtonFormField<int>(
                  initialValue: _mataKuliahId,
                  decoration: const InputDecoration(labelText: 'Mata Kuliah'),
                  items: daftarMataKuliah
                      .where((mataKuliah) => mataKuliah.id != null)
                      .map(
                        (mataKuliah) => DropdownMenuItem<int>(
                          value: mataKuliah.id,
                          child: Text(mataKuliah.nama),
                        ),
                      )
                      .toList(),
                  onChanged: (nilai) {
                    setState(() => _mataKuliahId = nilai);
                  },
                ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _judulController,
                decoration: const InputDecoration(labelText: 'Judul'),
                validator: (nilai) => (nilai == null || nilai.trim().isEmpty)
                    ? 'Judul tugas wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _deskripsiController,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi (opsional)',
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _tenggatController,
                readOnly: true,
                onTap: _pilihTenggat,
                decoration: const InputDecoration(
                  labelText: 'Tenggat',
                  suffixIcon: Icon(Icons.calendar_today_outlined),
                ),
                validator: (nilai) => (nilai == null || nilai.isEmpty)
                    ? 'Tenggat wajib dipilih.'
                    : null,
              ),
              if (_pesanError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _pesanError!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _menyimpan ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _menyimpan ? null : _simpan,
          child: _menyimpan
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}

// =====================================================
// FORM TAMBAH MATA KULIAH
// =====================================================

class _FormMataKuliahDialog extends StatefulWidget {
  const _FormMataKuliahDialog();

  @override
  State<_FormMataKuliahDialog> createState() => _FormMataKuliahDialogState();
}

class _FormMataKuliahDialogState extends State<_FormMataKuliahDialog> {
  final _formKey = GlobalKey<FormState>();
  final _kodeController = TextEditingController();
  final _namaController = TextEditingController();
  final _dosenController = TextEditingController();
  final _semesterController = TextEditingController();

  bool _menyimpan = false;
  String? _pesanError;

  @override
  void dispose() {
    _kodeController.dispose();
    _namaController.dispose();
    _dosenController.dispose();
    _semesterController.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final semester = int.tryParse(_semesterController.text.trim());
    if (semester == null) {
      setState(() => _pesanError = 'Semester harus berupa angka.');
      return;
    }

    setState(() {
      _menyimpan = true;
      _pesanError = null;
    });

    final dosen = _dosenController.text.trim();
    final viewModel = context.read<MataKuliahViewModel>();

    final berhasil = await viewModel.tambah(
      MataKuliah(
        kode: _kodeController.text.trim(),
        nama: _namaController.text.trim(),
        dosen: dosen.isEmpty ? null : dosen,
        semester: semester,
      ),
    );

    if (!mounted) return;

    if (berhasil) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _menyimpan = false;
        _pesanError = viewModel.pesanError ?? 'Gagal menyimpan mata kuliah.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Mata Kuliah'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _kodeController,
                decoration: const InputDecoration(labelText: 'Kode'),
                validator: (nilai) => (nilai == null || nilai.trim().isEmpty)
                    ? 'Kode mata kuliah wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _namaController,
                decoration: const InputDecoration(labelText: 'Nama'),
                validator: (nilai) => (nilai == null || nilai.trim().isEmpty)
                    ? 'Nama mata kuliah wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _dosenController,
                decoration: const InputDecoration(
                  labelText: 'Dosen (opsional)',
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _semesterController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Semester'),
                validator: (nilai) {
                  final teks = nilai?.trim() ?? '';
                  if (teks.isEmpty) return 'Semester wajib diisi.';
                  if (int.tryParse(teks) == null) {
                    return 'Semester harus berupa angka.';
                  }
                  return null;
                },
              ),
              if (_pesanError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _pesanError!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _menyimpan ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _menyimpan ? null : _simpan,
          child: _menyimpan
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}
