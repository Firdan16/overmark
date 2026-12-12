# Overmark — roadmap

Versi sekarang: **0.6.0 Pintar**. Urutan ke depan: perkuat pondasi dulu, lalu
ringkaskan API, lalu jadikan Overmark bantuan yang hidup setelah hari pertama.
Target bulan adalah perkiraan (satu rilis per 6–8 minggu).

Ide lama (DX, Bubble, Beacon, Sopan, Tangan, Rapi) tidak hilang; semuanya
dipetakan ke rilis di bawah. Tabel di akhir menunjukkan ke mana tiap paket
lama pergi.

```mermaid
flowchart LR
  r03["0.3 Kokoh"] --> r04["0.4 Ringkas"]
  r04 --> r05["0.5 Bantuan menetap"]
  r05 --> r06["0.6 Pintar"]
  r06 --> r10["1.0 Stabil"]
```

## 0.3 Kokoh — selesai

Tur yang bisa diikuti screen reader, event yang bisa diukur, dan bersih di
Flutter terbaru. Detail di [CHANGELOG](../CHANGELOG.md).

- Announcements (`showAnnouncement`, `showAnnouncementOnce`).
- Aksesibilitas: live region per step, tombol berlabel, app di belakang scrim
  disembunyikan dari screen reader (kecuali action step dan whisper), kontrol
  pindah baris di teks besar.
- `onEvent` untuk analytics, `OvermarkStep.id`.
- `OvermarkKeys` untuk widget test.
- Minimum Flutter 3.27; import Material dikumpulkan di satu file.

Belum selesai dari rencana 0.3: teks kartu yang sempat kosong di web belum
bisa direproduksi di Chromium headless, jadi belum ada perbaikan.

## 0.4 Ringkas — selesai

Kode tur lebih pendek. (Dulu paket **DX**.)

- `OvermarkScope` di root untuk theme, label, config, dan storage default.
- `OvermarkAnchor(id: 'start')` sebagai alternatif `GlobalKey`; action gate
  selesai otomatis saat anchor diketuk.
- Satu slot untuk tur dan announcement. Dengan
  `whenBusy: OvermarkWhenBusy.queue`, yang kedua antri dengan prioritas dan
  tidak hilang sebagai `notShown`. Default tetap `skip` supaya perilaku 0.3
  tidak berubah diam-diam.
- Paket pendamping opsional `overmark_prefs` (inti tetap zero dependency).
- Peringatan di debug kalau tur lebih dari 5 langkah.

Gerbang: Quick start di README sekitar 15 baris; API lama tetap jalan
(satu-satunya perubahan sumber: `anchorKey` sekarang nullable).

## 0.5 Bantuan menetap — selesai

Overmark berguna setelah first-run. (Dulu paket **Beacon**, ditambah ide baru.)

- `OvermarkBeacon`: titik pulse di fitur, ketuk untuk whisper satu langkah.
  Hilang selamanya setelah titik atau fiturnya diketuk; bisa dimunculkan lagi
  dengan `forget` + `OvermarkBeacon.refreshAll()`.
- `OvermarkChecklist` + `OvermarkChecklistController`: daftar tugas onboarding
  dengan progres; tiap item bisa memulai tur, menjalankan `onStart`, atau
  dicentang app lewat `complete(itemId)`.
- Launcher: `OvermarkLauncherButton` dan `Overmark.showLauncher` membuka sheet
  daftar tur, dengan lencana "Seen" untuk tur yang sudah dilihat.
- `OvermarkForgetfulStorage` (`forget(id)`), dipakai storage bawaan dan
  `overmark_prefs`.

Gerbang: app contoh Still memakai checklist, beacon, dan launcher di tab
Focus; You → Data → Reset memunculkan semuanya lagi. Terpenuhi.

## 0.6 Pintar — versi ini

Tidak mengajari yang sudah bisa; mengajar dengan melakukan. (Dulu paket
**Sopan** dan sebagian **Tangan**.)

- What's New per versi app: `Overmark.showWhatsNew` + `OvermarkRelease`
  (announcement + tur pendek lewat tombol "Show me"). Install baru tidak
  melihat apa-apa; setelah update, semua rilis yang terlewat tampil sekaligus.
- `visibleIf` dan sinyal pemakaian (`markUsed`, `skipIfUsed`,
  `OvermarkAnchor(marksUsed: true)`) untuk melewati step.
- Input gate (`OvermarkStepGate.input`, maju saat user mengetik) dan
  navigate-then-highlight (`OvermarkStep.navigate`).
- Pointer jari sederhana di action step (`OvermarkTheme.tapHint`, dari
  **Bubble**).

Gerbang: lab Still punya demo untuk kelimanya, dan Still memanggil
`showWhatsNew` saat dibuka. Terpenuhi.

## 1.0 Stabil — target Okt 2027

- API publik dibekukan, panduan migrasi dari 0.x.
- Minimum Flutter 3.47; pindah dari `package:flutter/material.dart` (condong
  ke inti berbasis `widgets.dart` supaya tetap zero dependency).
- Golden test untuk terang, gelap, RTL, dan teks besar.

## Setelah 1.0

Visual **Bubble** (ekor kartu, preset tema), gesture gate swipe/long-press
(**Tangan**), tur dari JSON remote, perekam tur di mode debug.

## Ke mana paket lama pergi

| Paket lama | Sekarang |
| --- | --- |
| Rapi | 0.3 (aksesibilitas, teks besar, test); bug web masih terbuka |
| DX | 0.4 |
| Beacon | 0.5, bersama checklist dan launcher |
| Sopan | event di 0.3, antrian di 0.4, What's New dan step bersyarat di 0.6 |
| Tangan | input gate dan navigate-then-highlight di 0.6, gesture setelah 1.0 |
| Bubble | pointer jari di 0.6, sisanya setelah 1.0 |
