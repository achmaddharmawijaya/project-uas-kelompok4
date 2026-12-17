# Pengelola Tugas Kuliah

Aplikasi Flutter untuk mahasiswa mengelola **mata kuliah** dan **tugas**:
mencatat tugas, memantau tenggat, memfilter, dan menandai tugas selesai.
Aplikasi berjalan **sepenuhnya offline** dan menyimpan data di perangkat
dengan SQLite. Tidak ada server, login daring, atau sinkronisasi cloud.

---

## Daftar Isi

1. [Fitur](#fitur)
2. [Arsitektur](#arsitektur)
3. [Skema Tabel dan Relasi](#skema-tabel-dan-relasi)
4. [Cara Menjalankan Proyek](#cara-menjalankan-proyek)
5. [Cara Menjalankan Tes](#cara-menjalankan-tes)
6. [Data Contoh Fiktif (Demo)](#data-contoh-fiktif-demo)
7. [Hasil Uji](#hasil-uji)

---

## Fitur

**Mata Kuliah**
- Tambah, lihat daftar, lihat detail, ubah, hapus
- Pencarian berdasarkan kode atau nama
- Kode unik, semester divalidasi

**Tugas**
- Tambah, lihat daftar, lihat detail, ubah, hapus, ubah status
- Relasi ke mata kuliah (foreign key)
- Status terbatas: `belum_dikerjakan`, `dikerjakan`, `selesai`
- Pencarian judul, filter berdasarkan mata kuliah/status
- Urut berdasarkan tenggat, daftar tugas terlambat

**Ringkasan (dashboard)**
- Jumlah seluruh tugas, per status, dan jumlah tugas terlambat

**Aturan keterlambatan**
- Tugas terlambat jika tenggat **sudah lewat** dan status **bukan** `selesai`
- Tugas yang tenggatnya hari ini belum dianggap terlambat
- Perbandingan hanya memakai tanggal (jam/menit diabaikan)

---

## Arsitektur

Pola **MVVM berlapis** (Model - View - ViewModel - Repository - Database):

```
┌──────────────────────────────────────────────────────────────┐
│                         VIEW (UI)                            │
│  lib/screens/home_screen.dart                                │
│  Menampilkan state dan meneruskan aksi pengguna.              │
└──────────────────────────▲───────────────────┬───────────────┘
                           │ context.watch      │ context.read
                           │ (baca state)       │ (panggil aksi)
┌──────────────────────────┴───────────────────▼───────────────┐
│                        VIEWMODEL                             │
│  lib/viewmodels/base_viewmodel.dart                          │
│  lib/viewmodels/mata_kuliah_viewmodel.dart                   │
│  lib/viewmodels/tugas_viewmodel.dart                         │
│  ChangeNotifier + Provider: state loading/sukses/kosong/error│
│  Validasi dan aturan bisnis ada di lapisan ini.               │
└──────────────────────────▲───────────────────┬───────────────┘
                           │ hasil data         │ panggil method
┌──────────────────────────┴───────────────────▼───────────────┐
│                       REPOSITORY                             │
│  lib/repositories/mata_kuliah_repository.dart                │
│  lib/repositories/tugas_repository.dart                      │
│  Semua query SQL: CRUD, pencarian, filter, ringkasan.         │
└──────────────────────────▲───────────────────┬───────────────┘
                           │ Query hasil        │ SQL parameterized
┌──────────────────────────┴───────────────────▼───────────────┐
│                  DATABASE (SQLite)                            │
│  lib/database/database_helper.dart  (singleton)              │
│  File: pengelola_tugas.db                                     │
│  Tabel: mata_kuliah, tugas                                   │
└──────────────────────────────────────────────────────────────┘
```

**Alur data singkat:**

```
View -> ViewModel -> Repository -> SQLite
SQLite -> Repository -> ViewModel -> View
```

Contoh: pengguna menekan tombol hapus
→ `TugasViewModel.hapus()` (validasi)
→ `TugasRepository.delete()` (SQL)
→ SQLite
→ ViewModel menyegarkan daftar + ringkasan
→ `notifyListeners()`
→ UI rebuild otomatis.

**Struktur folder:**

```
lib/
├── main.dart                 # bootstrap: Provider + MaterialApp
├── database/
│   └── database_helper.dart  # koneksi & schema SQLite (singleton)
├── models/                   # MataKuliah, Tugas, StatusTugas, RingkasanTugas
├── repositories/             # seluruh query SQL
├── viewmodels/               # state + validasi (ChangeNotifier)
├── utils/
│   └── validators.dart       # aturan validasi
├── exceptions/
│   └── validation_exception.dart
└── screens/
    └── home_screen.dart      # UI (dikerjakan tim frontend)

test/
├── database_test.dart        # CRUD & foreign key
├── tugas_rules_test.dart     # aturan terlambat, status, ringkasan, persistensi
├── viewmodel_test.dart       # state & validasi ViewModel
├── widget_test.dart          # aksi UI pada kartu tugas
├── demo_skenario_test.dart   # skenario demo utuh (dengan data fiktif)
├── fakes.dart                # repository palsu untuk widget test
└── test_helper.dart          # setup database temporary untuk test
```

---

## Skema Tabel dan Relasi

Database: SQLite (`pengelola_tugas.db`), dengan `PRAGMA foreign_keys = ON`.

### Tabel `mata_kuliah`

| Kolom    | Tipe    | Constraint                   | Keterangan               |
| -------- | ------- | ---------------------------- | ------------------------ |
| id       | INTEGER | PRIMARY KEY AUTOINCREMENT    | ID unik                  |
| kode     | TEXT    | NOT NULL, UNIQUE             | Kode mata kuliah, unik   |
| nama     | TEXT    | NOT NULL                     | Nama mata kuliah         |
| dosen    | TEXT    | -                            | Opsional (boleh NULL)    |
| semester | INTEGER | NOT NULL                     | Divalidasi 1-14 di ViewModel |

### Tabel `tugas`

| Kolom          | Tipe    | Constraint                          | Keterangan                               |
| -------------- | ------- | ----------------------------------- | ---------------------------------------- |
| id             | INTEGER | PRIMARY KEY AUTOINCREMENT           | ID unik                                  |
| mata_kuliah_id | INTEGER | NOT NULL, FOREIGN KEY               | Mengacu ke `mata_kuliah(id)`              |
| judul          | TEXT    | NOT NULL                            | Judul tugas                              |
| deskripsi      | TEXT    | -                                   | Opsional (boleh NULL)                    |
| tenggat        | TEXT    | NOT NULL                            | Tanggal `YYYY-MM-DD`                      |
| status         | TEXT    | NOT NULL, DEFAULT 'belum_dikerjakan' | CHECK hanya 3 nilai yang diizinkan        |
| created_at     | TEXT    | NOT NULL                            | Waktu dibuat (ISO-8601)                   |
| updated_at     | TEXT    | NOT NULL                            | Waktu terakhir diubah (ISO-8601)          |

### Relasi

```
┌───────────────────────┐            ┌─────────────────────────────┐
│      mata_kuliah      │ 1        N │            tugas            │
├───────────────────────┤────────────├─────────────────────────────┤
│ id         (PK)       │            │ id              (PK)        │
│ kode       (UNIQUE)   │            │ mata_kuliah_id  (FK) ──┐    │
│ nama                  │◄───────────┼────────────────────────┘    │
│ dosen                 │            │ judul                       │
│ semester              │            │ deskripsi                   │
└───────────────────────┘            │ tenggat                     │
                                     │ status                      │
                                     │ created_at, updated_at      │
                                     └─────────────────────────────┘
```

- **Satu mata kuliah memiliki banyak tugas** (relasi 1 : N).
- `FOREIGN KEY (mata_kuliah_id) REFERENCES mata_kuliah(id)`
  - `ON UPDATE CASCADE` - id mata kuliah berubah → ikut menyesuaikan.
  - `ON DELETE RESTRICT` - mata kuliah **tidak bisa dihapus** selama masih
    punya tugas (mencegah data tugas yatim). Pesan error ditampilkan ke pengguna.
- **Index** untuk mempercepat query:
  - `idx_tugas_mata_kuliah` pada `tugas(mata_kuliah_id)`
  - `idx_tugas_tenggat_status` pada `tugas(tenggat, status)`

---

## Cara Menjalankan Proyek

### Prasyarat
- Flutter SDK (Dart `^3.9.0`)
- Emulator/perangkat **Android**, atau desktop Windows/Linux/macOS

> **Catatan:** aplikasi ini **tidak mendukung web/browser**, karena
> `sqflite` dan `path_provider` tidak punya implementasi di web.
> Jika dijalankan di Chrome akan muncul pesan yang menjelaskan hal ini.

### Langkah

```bash
# 1. Masuk ke folder proyek
cd project-uas-kelompok4

# 2. Unduh dependency
flutter pub get

# 3. Siapkan perangkat:
#    - Android emulator (contoh):
flutter emulators --launch Medium_Phone
#    - atau sambungkan HP Android dengan USB debugging
#    - di desktop Windows/Linux/macOS butuh folder platform (windows/, linux/, macos/)

# 4. Jalankan aplikasi
flutter run

# 5. (Opsional) Build APK
flutter build apk --debug
```

Data disimpan di direktori aplikasi perangkat (bukan cache),
sehingga tetap ada setelah aplikasi ditutup dan dibuka kembali.

---

## Cara Menjalankan Tes

```bash
# Cek kualitas kode (harus "No issues found")
flutter analyze

# Jalankan seluruh test (unit + widget)
flutter test

# Jalankan satu file test saja (contoh)
flutter test test/demo_skenario_test.dart

# Cek format kode
dart format --output=none --set-exit-if-changed lib test
```

Test memakai database temporary yang dibuat di `setUp` dan dihapus di
`tearDown`, jadi data asli tidak tersentuh dan hasilnya deterministik
(tanggal uji memakai nilai tetap di masa lalu/masa depan, bukan acak).

---

## Data Contoh Fiktif (Demo)

Semua nama di bawah adalah fiktif dan dipakai saat demo/pengujian.

**Mata kuliah**

| Kode  | Nama              | Dosen           | Semester |
| ----- | ----------------- | --------------- | -------- |
| IF101 | Pemrograman Mobile | Bu Rina Kartika | 3        |
| IF102 | Basis Data         | Pak Dedi Santoso | 3       |

**Tugas** (contoh kondisi pada 17 Desember 2026)

| Judul         | Mata Kuliah | Tenggat    | Status           | Keterangan                         |
| ------------- | ----------- | ---------- | ---------------- | ---------------------------------- |
| Latihan SQL   | IF101       | 2026-12-20 | belum_dikerjakan | Belum terlambat                    |
| Membuat ERD   | IF102       | 2026-12-05 | selesai          | Tenggat lewat tapi tidak terlambat |
| Presentasi UI | IF101       | 2026-12-10 | dikerjakan       | Tenggat lewat → terlambat          |

Hasil ringkasan yang diharapkan dari data di atas:
total **3**, belum dikerjakan **1**, dikerjakan **1**, selesai **1**, terlambat **1**.

---

## Hasil Uji

> **Metode:** skenario UI dijalankan otomatis melalui widget test
> (`test/demo_skenario_test.dart`) yang mengisi form dan menekan tombol
> persis seperti pengguna, memakai data fiktif di atas. Aturan backend diuji
> di `tugas_rules_test.dart`, `viewmodel_test.dart`, dan `database_test.dart`.
> Untuk demo langsung, jalankan aplikasi di emulator lalu ulangi langkah
> yang sama.

### A. Skenario Demo (UI)

| No | Skenario          | Langkah                                                                 | Hasil yang diharapkan                       | Hasil aktual                         | Status |
| -- | ----------------- | ----------------------------------------------------------------------- | ------------------------------------------ | ------------------------------------ | ------ |
| 1  | Tambah mata kuliah | Tab Mata Kuliah → tombol + → isi IF101 / Pemrograman Mobile / Bu Rina Kartika / 3 → Simpan | Data muncul di daftar dan tersimpan | Data muncul di daftar, tersimpan di repository | ✅ Berhasil |
| 2  | Tambah tugas      | Tab Tugas → tombol + → isi "Latihan SQL", deskripsi, pilih mata kuliah, pilih tenggat → Simpan | Tugas muncul di daftar tugas               | Tugas muncul di daftar, tersimpan    | ✅ Berhasil |
| 3  | Tandai selesai    | Tekan ikon centang pada kartu tugas                                      | Status berubah menjadi "Selesai"           | Status menjadi `selesai`, chip "Selesai" tampil | ✅ Berhasil |
| 4  | Hapus tugas       | Tekan ikon hapus → konfirmasi "Hapus"                                    | Tugas hilang dan daftar kembali kosong      | Tugas terhapus, tampil "Belum ada tugas." | ✅ Berhasil |

### B. Aturan Backend

| No | Kasus                                                   | Hasil yang diharapkan                              | Status |
| -- | ------------------------------------------------------- | -------------------------------------------------- | ------ |
| 5  | Hapus mata kuliah yang masih punya tugas                  | Ditolak database (`ON DELETE RESTRICT`) + pesan jelas | ✅ Lulus |
| 6  | Kode mata kuliah duplikat                                | Ditolak dengan pesan "sudah dipakai"                | ✅ Lulus |
| 7  | Semester di luar rentang (mis. 99)                        | Ditolak dengan pesan validasi                      | ✅ Lulus |
| 8  | Tenggat tidak valid (mis. 2026-02-30)                     | Ditolak dengan pesan validasi                      | ✅ Lulus |
| 9  | Ubah status tidak dikenal (mis. `status_ngawur`)         | Ditolak (`ArgumentError`)                          | ✅ Lulus |
| 10 | Tugas tenggat lampau & belum selesai                      | Masuk daftar terlambat                             | ✅ Lulus |
| 11 | Tugas selesai dengan tenggat lampau                       | Tidak dianggap terlambat                           | ✅ Lulus |
| 12 | Tugas yang tenggatnya hari ini                            | Belum dianggap terlambat                           | ✅ Lulus |
| 13 | Data tetap ada setelah database ditutup dan dibuka ulang | Data masih ada (persisten)                         | ✅ Lulus |
| 14 | Filter gabungan mata kuliah + status                     | Hanya menampilkan data yang cocok                  | ✅ Lulus |

### Ringkasan hasil

```
flutter analyze -> No issues found!
flutter test    -> All tests passed! (23 test)
```

| File test                 | Jumlah test | Cakupan                                       |
| ------------------------- | ----------- | --------------------------------------------- |
| database_test.dart        | 4           | CRUD, foreign key, pembatasan hapus            |
| tugas_rules_test.dart     | 8           | terlambat, status, ringkasan, filter, persistensi |
| viewmodel_test.dart       | 9           | state, validasi, refresh ringkasan             |
| widget_test.dart          | 1           | aksi tandai selesai dari UI                    |
| demo_skenario_test.dart   | 1           | skenario demo utuh dari UI                    |
