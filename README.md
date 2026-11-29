# # Airly

Airly adalah aplikasi mobile berbasis Flutter untuk memantau kualitas udara (Air Quality Index/AQI) melalui peta interaktif. Pengguna dapat melihat informasi kualitas udara pada lokasi yang tersedia, memilih lokasi untuk melihat detail kualitas udara, serta menjelajahi peta dengan marker yang menyesuaikan tingkat zoom.

## Fitur

- **Peta interaktif** menggunakan OpenStreetMap.
- **Informasi kualitas udara (AQI)** dari API Open-Meteo Air Quality.
- **Marker bertingkat untuk Indonesia**:
  - Provinsi pada tingkat zoom tertentu.
  - Kabupaten/kota pada tingkat zoom lebih dekat.
  - Kecamatan pada tingkat zoom lebih detail.
- **Marker kota dunia** untuk tampilan peta berskala global.
- **Lokasi pengguna melalui GPS**, jika layanan lokasi dan izin perangkat tersedia.
- **Lokasi fallback Makassar** apabila lokasi pengguna tidak dapat diperoleh.
- **Detail kualitas udara dan data prakiraan** untuk lokasi yang dipilih.
- **Pemuatan data marker secara bertahap** dan pembatasan request per batch untuk membantu mengurangi penggunaan API.

> Ketersediaan data kualitas udara bergantung pada API dan lokasi yang diminta. Fitur lokasi pengguna juga bergantung pada izin serta layanan lokasi perangkat.

## Teknologi

- [Flutter](https://flutter.dev/) — framework aplikasi mobile
- [Dart](https://dart.dev/) — bahasa pemrograman
- [flutter_map](https://pub.dev/packages/flutter_map) — peta interaktif
- [OpenStreetMap](https://www.openstreetmap.org/) — tile peta
- [Open-Meteo Air Quality API](https://air-quality-api.open-meteo.com/) — data kualitas udara
- [Geolocator](https://pub.dev/packages/geolocator) — akses lokasi perangkat

## Sumber Data

### Kualitas Udara
Airly menggunakan Open-Meteo Air Quality API untuk memperoleh data kualitas udara. Request marker menggunakan data AQI saat ini yang lebih ringan, sedangkan lokasi yang dipilih dapat memuat informasi tambahan dan data prakiraan.

### Peta
Tile peta menggunakan OpenStreetMap. Atribusi OpenStreetMap ditampilkan di aplikasi.

### Data Wilayah Indonesia
Data administratif Indonesia disimpan sebagai aset lokal aplikasi untuk mendukung marker hierarkis provinsi, kabupaten/kota, dan kecamatan.

## Struktur Proyek

```text
lib/
├── models/
│   ├── air_quality_model.dart
│   ├── location_model.dart
│   ├── map_city.dart
│   └── indonesia_region_model.dart
├── pages/
│   ├── dashboard_page.dart
│   └── map_page.dart
├── services/
│   ├── air_quality_service.dart
│   ├── geocoding_service.dart
│   ├── map_marker_service.dart
│   ├── indonesia_region_service.dart
│   └── indonesia_map_marker_service.dart
assets/
└── data/
    ├── countries.json
    ├── world_capitals.geojson
    └── indonesia/
        ├── provinces.*
        ├── regencies.*
        └── districts.*
test/
└── services/
    ├── indonesia_region_service_test.dart
    └── indonesia_map_marker_service_test.dart
```

## Menjalankan Proyek

### Prasyarat

- Flutter SDK
- Dart SDK (disertakan dalam Flutter)
- Android Studio, emulator, atau perangkat Android

### Instalasi

1. Clone repository:

   ```bash
   git clone <URL_REPOSITORY>
   ```

2. Masuk ke direktori proyek:

   ```bash
   cd Airly
   ```

3. Ambil dependencies:

   ```bash
   flutter pub get
   ```

4. Jalankan aplikasi:

   ```bash
   flutter run
   ```

## Testing

Jalankan seluruh test:

```bash
flutter test
```

Jalankan analyzer:

```bash
flutter analyze
```

## Catatan

- Izin lokasi perlu diberikan agar aplikasi dapat mencoba mendeteksi lokasi perangkat.
- Jika lokasi tidak tersedia, aplikasi menggunakan Makassar sebagai lokasi fallback.
- Data kualitas udara dan prakiraan bergantung pada ketersediaan layanan Open-Meteo.
- Marker pada peta dapat berubah mengikuti tingkat zoom dan wilayah yang sedang terlihat.
- Request data marker dibatasi dan dilakukan bertahap untuk membantu mengurangi request API.

## Atribusi

- Peta: © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright)
- Data kualitas udara: [Open-Meteo](https://open-meteo.com/)
