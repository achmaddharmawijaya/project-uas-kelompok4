
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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

   
      context.read<TugasViewModel>().muatSemua();
      context.read<MataKuliahViewModel>().muatSemua();
    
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
      body: SafeArea(
        child: halaman[halamanAktif],
      ),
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

  const BerandaPage({
    super.key,
    required this.onLihatSemua,
  });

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
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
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
                      style: TextStyle(
                        fontSize: 15,
                        color: Color(0xFF42658A),
                      ),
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
                      style: TextStyle(
                        color: Color(0xFF526477),
                      ),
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
                ...viewModel.daftarTugas.take(5).map(
                  (tugas) => _TugasCard(tugas: tugas),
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
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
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

  const _TugasCard({required this.tugas});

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
          Text(
            tugas.judul,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF263445),
            ),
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
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 5,
            ),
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
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 25, 20, 15),
              child: Text(
                'Daftar Tugas',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF263445),
                ),
              ),
            ),
            Expanded(
              child: viewModel.isLoading &&
                      viewModel.daftarTugas.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : viewModel.daftarTugas.isEmpty
                      ? const Center(
                          child: Text('Belum ada tugas.'),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                          ),
                          itemCount: viewModel.daftarTugas.length,
                          itemBuilder: (context, index) {
                            return _TugasCard(
                              tugas: viewModel.daftarTugas[index],
                            );
                          },
                        ),
            ),
          ],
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
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 25, 20, 15),
              child: Text(
                'Mata Kuliah',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF263445),
                ),
              ),
            ),
            Expanded(
              child: viewModel.isLoading &&
                      viewModel.daftarMataKuliah.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : viewModel.daftarMataKuliah.isEmpty
                      ? const Center(
                          child: Text('Belum ada mata kuliah.'),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                          ),
                          itemCount: viewModel.daftarMataKuliah.length,
                          itemBuilder: (context, index) {
                            final mataKuliah =
                                viewModel.daftarMataKuliah[index];

                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(
                                  color: Colors.grey.shade200,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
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
                            );
                          },
                        ),
            ),
          ],
        );
      },
    );
  }
}
