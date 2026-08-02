# 🍽️ Food Recognizer App

![Flutter](https://img.shields.io/badge/Flutter-3.44-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.12-0175C2?logo=dart&logoColor=white)
![TFLite](https://img.shields.io/badge/TensorFlow%20Lite-On--Device-FF6F00?logo=tensorflow&logoColor=white)

Aplikasi Flutter yang dapat mengenali jenis makanan dari foto menggunakan machine learning (TensorFlow Lite) secara on-device. Setelah makanan teridentifikasi, aplikasi otomatis mencari dan menampilkan informasi resep terkait (bahan & instruksi memasak) dari TheMealDB API.

---

## 📸 Demo

<p align="center">
  <img src="docs/screenshot-home.png" width="250" alt="Home Page" />
  <img src="docs/screenshot-result.png" width="250" alt="Result Page" />
</p>

> **Catatan:** Screenshot belum tersedia. Lihat bagian [Catatan untuk Kontributor](#catatan-untuk-kontributor) di bawah.

---

## ✨ Fitur Utama

- 📷 **Ambil foto makanan** langsung dari kamera device
- ✂️ **Crop gambar** sebelum diproses (aspect ratio 1:1, menggunakan image_cropper)
- 🤖 **Klasifikasi makanan** menggunakan model TensorFlow Lite dengan **2024 kategori makanan**
- ⚡ **Inferensi di background isolate** — UI tetap responsif selama proses klasifikasi
- 📊 **Menampilkan hasil prediksi** dengan confidence score (persentase)
- 🍳 **Integrasi TheMealDB API** — menampilkan resep terkait (thumbnail, daftar bahan, instruksi memasak) jika ditemukan di database

---

## 🛠️ Tech Stack

| Teknologi | Kegunaan |
|-----------|----------|
| **Flutter & Dart** (SDK ^3.12.0) | Framework UI cross-platform |
| **tflite_flutter** ^0.12.1 | Inferensi model TensorFlow Lite on-device |
| **Provider** ^6.1.2 | State management |
| **image_picker** ^1.2.3 | Pengambilan foto dari kamera |
| **image_cropper** ^12.2.1 | Crop gambar sebelum inferensi |
| **image** ^4.3.0 | Decode & resize gambar untuk preprocessing |
| **http** ^1.2.1 | HTTP client untuk TheMealDB API |

---

## 🧠 Model Machine Learning

| Spesifikasi | Detail |
|-------------|--------|
| **Input** | Gambar RGB 224×224 piksel |
| **Output** | Probabilitas untuk 2024 kategori makanan |
| **Format** | TensorFlow Lite (.tflite) |
| **Inferensi** | On-device, di dalam background isolate |
| **Sumber** | Kaggle (disediakan oleh Dicoding untuk submission kelas) |

### ⚠️ Limitasi Model

Model ini **hanya** mengklasifikasikan jenis makanan. Model **tidak bisa**:
- Menentukan apakah suatu makanan aman dimakan
- Memperkirakan bahan atau komposisi makanan
- Menghitung informasi nutrisi/kalori
- Mendeteksi apakah gambar yang diberikan adalah makanan atau bukan

---

## 🚀 Cara Menjalankan

### Prasyarat
- Flutter SDK ≥ 3.12.0 ([panduan instalasi](https://docs.flutter.dev/get-started/install))
- Device Android fisik atau emulator (fitur kamera memerlukan device)

### Langkah-langkah

```bash
# Clone repository
git clone <URL_REPO_INI>
cd <NAMA_REPO>

# Install dependencies
flutter pub get

# Jalankan di device/emulator
flutter run
```

> **Catatan:** Fitur kamera mungkin tidak berfungsi di emulator. Disarankan menggunakan device Android fisik untuk pengalaman terbaik.

---

## 📁 Struktur Project

```
lib/
├── main.dart                          # Entry point aplikasi
├── controller/
│   ├── classifier_controller.dart     # Logic inferensi ML + isolate management
│   ├── home_controller.dart           # State management halaman utama
│   ├── meal.dart                      # Data model Meal (parsing JSON MealDB)
│   └── meal_service.dart              # HTTP client untuk TheMealDB API
├── ui/
│   ├── home_page.dart                 # Halaman utama (kamera + tombol analyze)
│   └── result_page.dart               # Halaman hasil prediksi + resep
└── widget/
    └── classification_item.dart       # Widget untuk menampilkan label & score

assets/
└── models/
    ├── 1.tflite                       # Model TensorFlow Lite
    └── probability-labels-en.txt      # 2024 label kategori makanan
```

---

## 🔄 Alur Kerja Aplikasi

```
Ambil Foto (Kamera)
       │
       ▼
  Crop Gambar (1:1)
       │
       ▼
Preprocessing (resize 224×224, normalisasi)
       │
       ▼
Inferensi TFLite (background isolate)
       │
       ▼
Hasil: Label + Confidence Score
       │
       ▼
Cari Resep di TheMealDB API
       │
       ▼
Tampilkan Resep (bahan + instruksi)
```

---

## 📝 Catatan Submission

Project ini dibuat sebagai **submission akhir** kelas Dicoding **"Belajar Penerapan Machine Learning untuk Flutter"**.

- 🔗 Kelas: [Belajar Penerapan Machine Learning untuk Flutter](https://www.dicoding.com/academies/758)
- 🏅 Predikat: **Skilled** (Level B — Mahir) di semua kriteria penilaian:
  - ✅ Pengambilan Gambar
  - ✅ Machine Learning
  - ✅ Halaman Prediksi

---

## 📄 Lisensi

Project ini dibuat untuk keperluan pembelajaran dan submission kelas Dicoding. Tidak menggunakan lisensi formal.

---

<a id="catatan-untuk-kontributor"></a>

## 📌 Catatan untuk Kontributor

Sebelum push ke GitHub, pastikan menambahkan screenshot ke folder `docs/`:
1. Buat folder `docs/` di root project
2. Ambil screenshot dari device:
   - `docs/screenshot-home.png` — Tampilan halaman utama (sebelum dan/atau sesudah ambil foto)
   - `docs/screenshot-result.png` — Tampilan halaman hasil prediksi dengan resep
3. Commit dan push bersama README
