# e-PANTAU MDJ: Modul Pemasangan

**Sistem Pemantauan Tugasan dan Rondaan Berjadual, Majlis Daerah Jelebu**
Versi sistem: 3.3.0 · Untuk: Unit ICT / pentadbir teknikal

Modul ini menerangkan cara memasang e-PANTAU MDJ dari awal di bawah akaun Google milik Majlis,
sehingga sistem sedia digunakan oleh semua pegawai. Anggaran masa: 1 hingga 2 jam.

---

## Bahagian A: Gambaran keseluruhan

```
Pengguna (pelayar web: Chrome, Safari, Edge, Firefox - telefon atau komputer)
        │  HTTPS
        ▼
Laman web e-PANTAU (Netlify)  ───►  Aplikasi web Google Apps Script (pautan /exec)
                                       ├─ Google Sheet  = pangkalan data
                                       ├─ Google Drive  = gambar pemeriksaan
                                       ├─ Pencetus 15 minit = jana tugasan, peringatan, tanda LEWAT
                                       └─ Gmail         = e-mel notifikasi dan kod tetapan semula
```

Sistem ini mempunyai dua pintu masuk. Kedua-duanya menggunakan pangkalan data yang sama:

| Pintu masuk | Untuk siapa | Fungsi |
|---|---|---|
| **Laman web e-PANTAU** (contoh: `https://epantau-mdj.netlify.app`) | **Semua pengguna** | Semua fungsi, termasuk laporan bergambar, GPS, kehadiran dan peta langsung |
| **Papan pemuka Apps Script** (pautan `/exec`) | YDP, Ketua Jabatan, Pentadbir | Ringkasan, tugasan, isu, laporan dan arahan baharu. Pegawai hanya boleh melihat senarai tugasan di sini. |

### Fail yang diserahkan

| Fail / folder | Kandungan |
|---|---|
| `apps_script/` | Kod pelayan: 9 fail `.gs`, 3 fail `.html` dan `appsscript.json` |
| `lib/`, `web/`, `pubspec.yaml` | Kod sumber laman web e-PANTAU (Flutter) |
| `build_web.bat` | Skrip untuk membina laman web |
| `docs/PANDUAN_PENGGUNA.md` | Panduan pengguna |
| `SETUP.md`, `docs/OPERATIONS.md` | Rujukan teknikal (Bahasa Inggeris) |

### Keperluan

- Sebuah komputer Windows dengan pelayar web.
- Akaun Google khas untuk sistem (Bahagian B).
- Untuk membina laman web (Bahagian F) sahaja: **Flutter SDK 3.44 atau lebih baharu**
  (<https://docs.flutter.dev/get-started/install/windows>). Langkah ini boleh dilakukan oleh
  pembangun sistem bagi pihak Majlis.

---

## Bahagian B: Cipta akaun Google sistem

1. Buka <https://accounts.google.com/signup> dan cipta akaun **khas untuk sistem**, contohnya
   `epantau.mdj@gmail.com`. **Jangan gunakan akaun peribadi.** Pangkalan data, gambar dan kod
   akan dimiliki oleh akaun ini, dan semua e-mel sistem dihantar daripada alamat ini.
2. Hidupkan **Pengesahan 2 Langkah** (Akaun Google → Keselamatan). Sesiapa yang menguasai akaun
   ini menguasai semua data e-PANTAU.
3. Simpan kata laluan akaun di Unit ICT. Pastikan nombor telefon dan e-mel pemulihan ialah milik
   Majlis.

> **Had akaun Gmail percuma:** 100 e-mel sehari, iaitu cukup untuk lebih kurang 60 pegawai.
> Jika Majlis mempunyai Google Workspace, gunakan akaun Workspace (had 1,500 e-mel sehari).

---

## Bahagian C: Pasang pangkalan data dan kod Apps Script

Log masuk ke Google dengan akaun sistem dari Bahagian B, kemudian:

1. Buka <https://sheets.new>. Namakan hamparan **e-PANTAU MDJ - Pangkalan Data**.
2. Klik menu **Sambungan (Extensions) → Apps Script**. Tab baharu akan dibuka. Tukar nama projek
   (kiri atas) kepada **e-PANTAU MDJ API**.
3. Klik ikon gear (**Tetapan Projek**) dan tandakan
   **"Show 'appsscript.json' manifest file in editor"**.
4. Kembali ke editor (ikon **< >**). Buka `appsscript.json` dan gantikan seluruh kandungannya
   dengan kandungan fail `apps_script/appsscript.json`.
5. Cipta fail-fail berikut. Klik **+** di sebelah *Files*, pilih jenis seperti dalam jadual, dan
   taip nama **tanpa** `.gs` atau `.html`. Ejaan dan huruf besar mesti sama. Kemudian padam
   kandungan contoh dan tampal seluruh kandungan fail yang sepadan dari folder `apps_script/`.

   | Fail dalam `apps_script/` | Pilih jenis | Taip nama |
   |---|---|---|
   | `Code.gs` | (sudah wujud, gantikan kandungannya) | `Code` |
   | `Api.gs` | Script | `Api` |
   | `Auth.gs` | Script | `Auth` |
   | `Db.gs` | Script | `Db` |
   | `Mail.gs` | Script | `Mail` |
   | `Maintenance.gs` | Script | `Maintenance` |
   | `Monitoring.gs` | Script | `Monitoring` |
   | `Schema.gs` | Script | `Schema` |
   | `Setup.gs` | Script | `Setup` |
   | `Index.html` | HTML | `Index` |
   | `Styles.html` | HTML | `Styles` |
   | `App.html` | HTML | `App` |

6. Klik **Simpan** (ikon cakera).

---

## Bahagian D: Jalankan persediaan dan dapatkan kata laluan pentadbir

1. Dalam senarai fungsi di bahagian atas editor, pilih **`setup`**, kemudian klik **Jalankan (Run)**.
2. Google akan meminta kebenaran. Klik **Review permissions** dan pilih akaun sistem, kemudian klik
   **Advanced → Go to e-PANTAU MDJ API (unsafe) → Allow**. Amaran "unsafe" muncul kerana skrip ini
   milik Majlis sendiri dan bukan aplikasi awam. Ia selamat diteruskan.
3. Buka **Log pelaksanaan (Execution log)**. Anda akan melihat:
   ```
   Akaun pentadbir dicipta: epantau.mdj@gmail.com / k7Rm2xQp9a (kata laluan sekali guna, ...)
   Persediaan selesai. Pangkalan data: https://docs.google.com/spreadsheets/d/...
   ```
4. **Salin kata laluan sekali guna itu sekarang.** Ia rawak, berbeza bagi setiap pemasangan, dan
   tidak disimpan dalam bentuk yang boleh dibaca. Jika hilang, gunakan **Lupa kata laluan?** di skrin
   log masuk dengan e-mel akaun sistem.
5. Kembali ke hamparan. Tab-tab berikut kini wujud: **Pengguna, Sesi, Jabatan, Lokasi, Jadual,
   Tugasan, Laporan, Isu, LogPerubahan, Notifikasi, Kehadiran, LogLokasi, Tetapan**.

> **Jangan jalankan `seedDemo`** pada sistem sebenar. Fungsi itu mencipta data contoh untuk ujian sahaja.
> Jika data contoh atau data ujian telah dimasukkan, jalankan **`clearTestData`** sebelum sistem
> digunakan. Fungsi ini memadam semua data kecuali tetapan sistem dan akaun pentadbir pemilik skrip,
> melog keluar semua pengguna, dan memindahkan folder gambar serta hamparan arkib ke Tong Sampah Drive.
> Buat salinan hamparan dahulu (**Fail → Buat salinan**) jika data ujian mungkin diperlukan lagi.
> `setup` pula selamat dijalankan semula pada bila-bila masa.

---

## Bahagian E: Terbitkan aplikasi web Apps Script

1. Klik **Deploy → New deployment**. Klik ikon gear di sebelah *Select type* dan pilih **Web app**.
2. Isikan maklumat berikut:
   - **Description:** `e-PANTAU 3.3.0`
   - **Execute as:** **Me**
   - **Who has access:** **Anyone**. Pastikan **bukan** "Anyone with Google account".
3. Klik **Deploy** dan salin **Web app URL**. Pautan ini berakhir dengan `/exec`. Simpan pautan ini
   kerana ia diperlukan dalam Bahagian F.
4. Uji pautan itu dalam tetingkap **inkognito**. Halaman log masuk e-PANTAU sepatutnya dipaparkan.
   Jika halaman log masuk Google yang dipaparkan, tetapan *Who has access* belum betul. Betulkan di
   **Deploy → Manage deployments → (pensel) → Who has access: Anyone → Version: New version → Deploy**.

---

## Bahagian F: Bina dan hos laman web e-PANTAU

Laman web ini ialah pintu masuk utama bagi semua pengguna. Pautan `/exec` dari Bahagian E dimasukkan
ke dalam laman web semasa ia dibina. Oleh itu, laman web mesti dibina **selepas** Bahagian E selesai.

### F1. Bina

1. Pada komputer yang mempunyai Flutter SDK, buka folder projek e-PANTAU.
2. Dwiklik **`build_web.bat`**.
3. Pada kali pertama, skrip akan meminta pautan. Tampal pautan `/exec` dari Bahagian E dan tekan Enter.
   Pautan disimpan dalam fail `api_url.txt` dan digunakan semula untuk binaan seterusnya. Untuk
   menukar pautan, padam fail `api_url.txt` dan jalankan skrip semula.
4. Tunggu sehingga mesej `✓ Built build\web` dipaparkan (lebih kurang 2 hingga 5 minit).

### F2. Hos di Netlify (percuma)

1. Log masuk ke <https://app.netlify.com> dengan akaun milik Majlis.
2. Klik **Add new site → Deploy manually**, kemudian seret folder **`build\web`** ke halaman itu.
3. Tukar nama laman di **Site configuration → Change site name**, contohnya `epantau-mdj`. Pautan
   laman akan menjadi `https://epantau-mdj.netlify.app`.
4. Buka pautan itu pada telefon dan pastikan halaman log masuk dipaparkan.

> Laman web **mesti** menggunakan HTTPS. Pelayar web menyekat kamera dan GPS pada laman HTTP biasa.
> Netlify menyediakan HTTPS secara automatik.

**Kemas kini laman web kemudian:** bina semula (F1), kemudian buka halaman **Deploys** laman di
Netlify dan seret folder `build\web` yang baharu. Pautan laman kekal sama.

---

## Bahagian G: Aplikasi Android (APK), pilihan

Pengguna biasanya menggunakan laman web, jadi bahagian ini boleh diabaikan. Jika Majlis ingin
mengedarkan fail APK juga, Majlis mesti mencipta **kunci tandatangan** sendiri terlebih dahulu.
Kunci ini kekal milik Majlis.

1. Buka Command Prompt dan jalankan arahan berikut (`keytool` disertakan bersama Android Studio):
   ```
   "C:\Program Files\Android\Android Studio\jbr\bin\keytool" -genkey -v -keystore C:\epantau\epantau-release.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias epantau
   ```
   Masukkan kata laluan yang kukuh apabila diminta, kemudian isikan maklumat Majlis.
2. Dalam folder projek, cipta fail **`android\key.properties`** dengan kandungan berikut:
   ```
   storePassword=<kata laluan keystore>
   keyPassword=<kata laluan kunci>
   keyAlias=epantau
   storeFile=C:/epantau/epantau-release.jks
   ```
3. Dwiklik **`build_apk.bat`**. APK akan dihasilkan di
   `build\app\outputs\flutter-apk\app-release.apk`.

> **Simpan fail `epantau-release.jks` dan kata laluannya di dua tempat yang selamat.** Android hanya
> menerima kemas kini yang ditandatangani dengan kunci yang sama. Jika kunci hilang, semua pengguna
> perlu membuang aplikasi dan memasangnya semula. Fail kunci dan `key.properties` tidak pernah
> dimasukkan ke dalam git.

---

## Bahagian H: Konfigurasi awal

Log masuk ke laman web e-PANTAU dengan e-mel akaun sistem dan kata laluan sekali guna dari Bahagian D.
Sistem akan meminta anda menukar kata laluan. Kata laluan baharu mesti mempunyai sekurang-kurangnya
8 aksara dengan huruf dan nombor.

1. **Jabatan → Tambah jabatan:** daftarkan jabatan-jabatan Majlis.
2. **Pengguna → Tambah pengguna:** cipta akaun YDP, Ketua Jabatan dan pegawai, dengan **alamat e-mel
   sebenar** setiap orang. Notifikasi dan kod tetapan semula kata laluan dihantar ke alamat itu.
   Setiap pengguna diberi kata laluan sementara dan wajib menukarnya semasa log masuk pertama.
   Pegawai juga boleh memohon akaun sendiri melalui **Mohon akaun**. Pentadbir kemudian
   mengaktifkannya di **Pengguna**.
3. Log masuk sebagai Ketua Jabatan → **Jadual → Lokasi Baharu:** daftarkan setiap lokasi pemantauan.
   Tekan **Guna lokasi semasa** semasa berada di lokasi itu untuk merekod koordinat GPS.
4. **Jadual Baharu:** cipta jadual berulang, contohnya *Pemeriksaan Tandas Awam, Isnin dan Khamis,
   sebelum 17:00*. Tugasan untuk 7 hari akan datang dijana serta-merta.
5. Pentadbir → **Lagi → Tetapan Sistem → Jalankan semakan tarikh akhir sekarang**. Selepas itu,
   semakan berjalan sendiri setiap 15 minit.
6. Tukar e-mel akaun pentadbir kepada e-mel pegawai ICT yang bertanggungjawab, jika perlu.

---

## Bahagian I: Ujian penerimaan (sebelum digunakan sepenuhnya)

Lakukan ujian berikut menggunakan data sebenar dan telefon sebenar (Android dan iPhone):

- [ ] Pentadbir log masuk dengan kata laluan sekali guna dan diwajibkan menukarnya
- [ ] Seorang pegawai memohon akaun, dan pentadbir mengaktifkannya
- [ ] Ketua Jabatan atau YDP memberi tugasan, dan pegawai menerima notifikasi dalam sistem serta e-mel
- [ ] Pegawai menghantar laporan dengan gambar kamera dan GPS menggunakan **Chrome (Android)** dan **Safari (iPhone)**
- [ ] Laporan dan gambar dipaparkan kepada Ketua Jabatan dan YDP
- [ ] Tugasan yang melepasi tarikh akhir bertukar kepada **LEWAT**, dan e-mel dihantar kepada pengurusan
- [ ] **Lupa kata laluan?**: kod 6 digit diterima melalui e-mel (semak juga folder Spam) dan kata laluan berjaya ditetapkan semula
- [ ] Daftar masuk dan daftar keluar kehadiran berfungsi
- [ ] Nama yang bermula dengan `=` dipaparkan sebagai teks biasa dalam hamparan
- [ ] E-mel ringkasan tugasan harian diterima sekitar jam 07:00 keesokan harinya

---

## Bahagian J: Kemas kini sistem

| Yang berubah | Tindakan |
|---|---|
| Fail dalam `apps_script/` | Tampal fail yang dikemas kini ke editor Apps Script, kemudian **Deploy → Manage deployments → (pensel) → Version: New version → Deploy**. Pautan `/exec` kekal sama. |
| Kod laman web (`lib/`) | Bina semula dengan `build_web.bat` dan seret folder `build\web` ke Netlify (Bahagian F) |
| Lajur pangkalan data baharu | Selepas menampal kod, jalankan `setup` sekali lagi. Lajur baharu ditambah tanpa memadam data. |

Jika langkah **New version** tidak dilakukan, sistem akan terus menjalankan kod lama.

---

## Bahagian K: Sandaran dan penyelenggaraan

- **Sejarah versi:** dalam hamparan, buka **Fail → Sejarah versi** untuk memulihkan keadaan terdahulu.
- **Sandaran bulanan:** **Fail → Muat turun → Microsoft Excel**, dan simpan salinannya di pelayan Majlis.
- **Gambar** disimpan dalam folder Drive **e-PANTAU MDJ - Gambar**, dengan satu subfolder bagi setiap bulan.
- **Arkib automatik:** log lokasi dan notifikasi yang berusia lebih 90 hari dipindahkan setiap malam
  (sekitar jam 02:00) ke hamparan **e-PANTAU MDJ - Arkib TTTT** (TTTT ialah tahun, contohnya Arkib 2027).
- **Amaran kegagalan:** jika semakan 15 minit atau tugas harian gagal, pentadbir menerima e-mel
  **AMARAN: … gagal**.
- **Keselamatan:** jangan beri sesiapa akses *Editor* kepada hamparan. Sesiapa yang boleh menyunting
  hamparan boleh mengubah data secara langsung tanpa melalui peraturan sistem.

---

## Bahagian L: Penyelesaian masalah

| Masalah | Punca dan penyelesaian |
|---|---|
| "Tiada sambungan ke pelayan" | Tetapan *Who has access* bukan **Anyone** (Bahagian E, langkah 4), atau tiada internet |
| "Tindakan tidak dikenali" | Kod baharu belum diterbitkan. Lakukan **New version → Deploy** (Bahagian J). |
| Halaman log masuk Google muncul apabila pautan `/exec` dibuka | Tetapan *Who has access* salah (Bahagian E, langkah 4) |
| GPS tidak dapat dikesan | Benarkan akses lokasi untuk pelayar (lihat Panduan Pengguna, Bahagian 2), dan pastikan laman dibuka melalui `https://` |
| E-mel tidak diterima | Semak folder Spam. Had 100 e-mel sehari mungkin telah dicapai. Akaun yang berakhir dengan `@demo.mdj` tidak menerima e-mel. |
| "Fungsi ini hanya boleh dijalankan oleh pemilik skrip" | Jalankan fungsi itu dari editor Apps Script semasa log masuk dengan akaun sistem |
| Kata laluan pentadbir hilang | Gunakan **Lupa kata laluan?** dengan e-mel pentadbir |
| Pengguna kehilangan akses kepada e-melnya | Pentadbir menukar e-mel pengguna itu di **Pengguna**, kemudian pengguna menggunakan **Lupa kata laluan?** |
