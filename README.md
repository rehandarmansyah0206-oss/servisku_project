# ServisKu - Aplikasi Pendataan Servis Bengkel Motor

Aplikasi Flutter (Android) dengan database lokal SQLite. Warna: navy, putih, oranye.

## Cara menjalankan

1. Pastikan Flutter SDK sudah terpasang (`flutter doctor`).
2. Ekstrak zip, buka terminal di folder `serviku`.
3. Buat folder platform Android (hanya sekali):

       flutter create --project-name serviku --org com.serviku --platforms=android .

4. Ambil dependensi dan jalankan:

       flutter pub get
       flutter run

5. Membuat APK:

       flutter build apk --release

   Hasil: `build/app/outputs/flutter-apk/app-release.apk`

Opsional: ubah `android:label` di `android/app/src/main/AndroidManifest.xml` menjadi `ServisKu`,
dan hapus `test/widget_test.dart` bawaan `flutter create` jika muncul error saat `flutter test`.

## Alur penggunaan

1. Daftar akun, lalu masuk.
2. Tambah **Pelanggan**, lalu **Kendaraan** milik pelanggan.
3. Buat **Servis Baru**: pilih pelanggan dan kendaraan, isi keluhan dan kerusakan,
   tambah rincian biaya jasa dan sparepart (total dihitung otomatis), pilih status.
4. Di detail servis: ubah status, edit, hapus, **Cetak Nota PDF** atau bagikan.
5. Menu **Laporan** menampilkan ringkasan per bulan dan bisa dicetak PDF.

## Struktur

    lib/
      main.dart, theme.dart, utils.dart, db.dart, pdf_nota.dart
      screens/ splash, auth, home, dashboard, customers, vehicles, services, report

Data tersimpan di SQLite (`serviku.db`) pada perangkat. Kata sandi disimpan sebagai hash SHA-256.

## Catatan platform

- Android / iOS: langsung jalan.
- Windows / Linux: langsung jalan (memakai sqflite_common_ffi).
- Web (Chrome/Edge): jalankan sekali setelah `flutter pub get`:

      flutter create --platforms=web .
      dart run sqflite_common_ffi_web:setup

  lalu `flutter run -d chrome`. Data web disimpan di browser (IndexedDB).
