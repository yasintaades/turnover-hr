# Panduan Lengkap Setup Firebase untuk Pemula — Aplikasi RetainHR

Panduan ini disusun khusus untuk Anda yang baru pertama kali menggunakan **Firebase** agar seluruh fitur berikut berjalan penuh secara live:
- **Firebase Authentication** (Login Email/Password, **Login With Google**, **Daftar Akun** + **Email Verifikasi**, **Lupa Password** via Email)
- **Firebase Cloud Messaging (FCM)** & koleksi **Notifikasi**
- **Cloud Firestore** (`users`, `notifications`, `retention_logs`, `mail`) dengan **output data real-time** di aplikasi mobile

---

## Langkah 1 — Buat Project di Firebase Console (Gratis / Spark Plan)
1. Buka [https://console.firebase.google.com](https://console.firebase.google.com) dan login dengan akun Google Anda.
2. Klik **Add project** (Tambah project).
3. Isi nama project, misalnya: `retain-hr-uas`.
4. Google Analytics boleh dimatikan (opsional) agar proses lebih cepat, lalu klik **Create project**.
5. Tunggu hingga selesai, lalu klik **Continue**.

---

## Langkah 2 — Aktifkan Firebase Authentication (Email/Password & Google)
1. Di menu sebelah kiri Firebase Console, klik **Build → Authentication**.
2. Klik **Get started**.
3. Di tab **Sign-in method**:
   - Klik **Email/Password** → aktifkan **Enable** → klik **Save**.
   - Klik **Add new provider** → pilih **Google** → aktifkan **Enable** → pilih **Support email for project** (email Google Anda) → klik **Save**.

> Dengan ini, fitur **Login Email**, **Daftar Akun**, **Email Verifikasi otomatis**, **Lupa Password (Reset Email)**, dan **Login With Google** sudah aktif di sisi server Firebase!

---

## Langkah 3 — Buat Database Cloud Firestore
1. Di menu sebelah kiri, klik **Build → Firestore Database**.
2. Klik **Create database**.
3. Pilih lokasi server terdekat, misalnya **`asia-southeast2` (Jakarta)** atau **`asia-southeast1` (Singapore)**.
4. Pilih **Start in production mode** (kita sudah menyiapkan aturan keamanan produksi di `firestore.rules`) → klik **Create**.

---

## Langkah 4 — Login Firebase CLI & Hubungkan ke Proyek Flutter
Buka terminal (PowerShell) di folder proyek `d:\semester 7\pemob\uas`, lalu jalankan berurutan:

### 4.1 Login ke akun Google Firebase Anda
```powershell
npx -y firebase-tools@latest login
```
Browser akan terbuka — pilih akun Google yang sama dengan Langkah 1 lalu klik **Allow**.

### 4.2 Pasang & jalankan FlutterFire CLI (mengisi `lib/firebase_options.dart` otomatis)
```powershell
dart pub global activate flutterfire_cli
flutterfire configure
```
- Pilih project **`retain-hr-uas`** yang baru Anda buat.
- Pilih platform: **android** dan **web** (tekan Space untuk centang, lalu Enter).
- `flutterfire configure` akan otomatis memperbarui `lib/firebase_options.dart` dan mengunduh `android/app/google-services.json`!

### 4.3 Deploy Firestore Security Rules (Produksi)
```powershell
npx -y firebase-tools@latest use <PROJECT_ID_ANDA>
npx -y firebase-tools@latest deploy --only firestore:rules,firestore:indexes
```
*(Ganti `<PROJECT_ID_ANDA>` dengan Project ID dari Firebase Console, misal `retain-hr-uas`.)*

---

## Langkah 5 — Cara Menjalankan & Menguji Semua Fitur Firebase

1. Jalankan backend .NET API (Terminal 1):
   ```powershell
   cd "d:\semester 7\pemob\uas\backend\RetainHr.Api"
   dotnet run
   ```
2. Jalankan aplikasi Flutter (Terminal 2):
   ```powershell
   cd "d:\semester 7\pemob\uas"
   flutter run -d chrome
   ```
   *(Atau `flutter run -d android` jika memakai HP/emulator Android.)*

### Checklist Pengujian untuk Laporan / Demo UAS:
1. **Daftar Akun + Notification Email Verifikasi:**
   - Di halaman Login, klik **Daftar Akun** → isi Nama, Email aktif Anda, dan Password → klik **Daftar Akun**.
   - Cek inbox email Anda → akan masuk **Email Verifikasi** resmi dari Firebase!
2. **Lupa Password (Notification Email Reset):**
   - Di halaman Login, klik **Lupa Password?** → masukkan email terdaftar → klik **Kirim Email Reset**.
   - Cek inbox email Anda → akan masuk **Email Reset Password** resmi dari Firebase!
3. **Login With Google:**
   - Di halaman Login, klik **Masuk dengan Google** → pilih akun Google → langsung masuk ke Dashboard!
4. **Output Data Cloud Firestore di Aplikasi Mobile:**
   - Di tab **Beranda**, scroll ke bagian **Catatan Retensi HR (Cloud Firestore)** → klik **+ Tambah** → simpan catatan → data langsung tersimpan di Firestore (`retention_logs`) dan langsung muncul sebagai output real-time di layar!
5. **Notifikasi Firebase:**
   - Klik ikon **Lonceng** di pojok kanan atas Beranda → klik **Kirim Alert** → notifikasi langsung tersimpan ke koleksi `notifications` & antrean `mail` di Firestore, dan langsung tampil di daftar **Output Notifikasi Firebase**.
