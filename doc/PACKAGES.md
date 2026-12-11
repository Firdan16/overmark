# Overmark — paket versi ke depan

Ini **bukan fitur yang sudah ada**. Versi sekarang adalah **0.2.0** (spotlight,
action gate, whisper, docking, glow, `showOnce`). Dokumen ini mengelompokkan
ide menjadi **enam paket cerita**, supaya kebayang rasanya di app — bukan
daftar ID yang tercerai.

Cara pilih: sebut nama paketnya (`DX`, `Bubble`, `Beacon`, `Sopan`, `Tangan`,
`Rapi`). Satu paket sudah cukup untuk satu rilis. Dua paket juga oke jika
ceritanya nyambung.

---

## Yang sudah ada hari ini (0.2.0)

Bayangkan app demo **Still** (timer fokus). Tour first-run kira-kira begini:

```
┌─────────────────────────────┐
│ ███████████████████████████ │  scrim gelap
│ ████┌───────────────┐██████ │
│ ████│  🔍 Search    │██████ │  hole rrect
│ ████└───────────────┘██████ │
│ ████        │         ██████ │  leader line
│ ████  ┌─────────────┐ ██████ │
│ ████  │ Find a book │ ██████ │  kartu sudut-bulat
│ ████  │ Search by…  │ ██████ │  judul + pesan
│ ████  │  ● ○ ○      │ ██████ │  dots
│ ████  │ Back   Next │ ██████ │
│ ████  └─────────────┘ ██████ │
│ ███████████████████████████ │
│     Focus  Sessions  You    │
└─────────────────────────────┘
```

Action step: lubang meneruskan tap ke tombol **Start** yang asli. Whisper:
scrim tipis, sisa UI masih bisa diketuk. Itu titik berangkat semua paket di
bawah.

```mermaid
flowchart LR
  now["0.2.0 sekarang"] --> dx["1 DX"]
  now --> bubble["2 Bubble"]
  now --> beacon["3 Beacon"]
  now --> sopan["4 Sopan"]
  now --> tangan["5 Tangan"]
  now --> rapi["6 Rapi"]
```

---

## 1. DX — “Tulis tour, bukan urus kunci”

**Untuk siapa:** kamu yang nulis `Overmark.show(...)`.
**User akhir tidak melihat paket ini.** Yang berubah: kode lebih pendek,
action gate tidak perlu disambung manual.

### Adegan developer

Sekarang:

```dart
final GlobalKey startKey = GlobalKey();

FilledButton(
  key: startKey,
  onPressed: () {
    startTimer();
    controller.completeAction(); // mudah lupa
  },
  child: const Text('Start'),
);

OvermarkStep(anchorKey: startKey, gate: OvermarkStepGate.action, ...);
```

Nanti:

```dart
OvermarkScope(
  storage: PrefsOvermarkStorage(),
  child: MaterialApp(...),
);

OvermarkAnchor(
  id: 'start',
  child: FilledButton(
    onPressed: startTimer, // tour menelan tap sendiri
    child: const Text('Start'),
  ),
);

OvermarkStep(anchor: 'start', gate: OvermarkStepGate.action, ...);
```

Tidak ada `GlobalKey` yang “nyasar”. Theme, labels, storage dipasang sekali di
root. Tour kedua yang bentrok masuk antrian, bukan hilang sebagai `notShown`.

### Isi paket

| Masuk | Tidak masuk |
| --- | --- |
| Widget `OvermarkAnchor` (id string) | Beacon di UI (itu paket 3) |
| `OvermarkScope` default theme/storage | Bentuk hole baru |
| Auto-complete saat child di-tap | Branching / what's new |
| Antrian tour sederhana | Remote JSON |
| Paket opsional `overmark_prefs` | |

**Kebayang suksesnya:** snippet README turun jadi ~15 baris. Resep action
gate tidak lagi “jangan lupa `completeAction`”.

---

## 2. Bubble — “Kartu yang ngomong ke tombol”

**Untuk siapa:** user yang lihat tour.
**Rasanya:** coach-mark klasik (iOS / Material Feature Discovery), bukan kartu
mengambang + garis tipis.

### Adegan di Still — step Start

```
┌─────────────────────────────┐
│ ░░░░░░░░░░░░░░░░░░░░░░░░░░░ │  scrim (boleh blur)
│                             │
│     Deep work · 25:00       │
│                             │
│         ╭─────────╮         │
│         │  START  │ ← tombol  terangkat di atas scrim
│         ╰────┬────╯         │    (bukan cuma dilubangi)
│              ▼              │
│         ╭──────────╮        │
│        <  Tap Start >       │  bubble + ekor menempel
│         │ mulai sesi│       │
│         ╰──────────╯        │
│              ☝️             │  pointer halus, lalu hilang
│                             │
│     Focus  Sessions  You    │
└─────────────────────────────┘
```

Perbedaan dari 0.2.0: garis leader diganti **ekor bubble**; target **naik ke
lapisan overlay** (masih tombol asli yang hidup); ada **isyarat jari** di
action step. Preset `OvermarkTheme.glass()` / `.cupertino()` / `.material3()`
supaya tidak merakit warna satu-satu.

### Isi paket

| Masuk | Tidak masuk |
| --- | --- |
| Speech bubble + ekor fisik | Beacon menetap di UI |
| Elevate / clone target | Gesture swipe/drag |
| Pointer / tangan animasi | What's new berversi |
| Preset tema (glass, M3, cupertino) | Media video di kartu |
| Mode kartu kompak (tooltip 1 baris) | |
| Bentuk pill / stadium | |

**Kebayang suksesnya:** GIF pub.dev langsung beda dari ShowcaseView. Orang
scroll pub.dev, berhenti di Overmark.

---

## 3. Beacon — “Bantuan yang tinggal di layar”

**Untuk siapa:** user yang sudah selesai first-run, tapi masih butuh bantuan
kecil.
**Rasanya:** bukan modal. Titik bernapas di pojok fitur. Tap → tip whisper.
UI tetap bisa dipakai.

### Adegan di Still — hari ke-3, bukan first launch

```
┌─────────────────────────────┐
│  Still                      │
│  🔍 Search              ✦   │  ← titik pulse di search
│                             │     (bukan scrim penuh)
│  Deep work                  │
│  Morning pages              │
│                             │
│         ( START )           │
│                             │
│  Recent                     │
│  · 25m deep work            │
└─────────────────────────────┘

     tap titik ✦

┌─────────────────────────────┐
│  🔍 Search────────┐         │
│                   ▼         │
│              ╭──────────╮   │
│              │ Ketik topik│  kartu kecil, scrim sangat tipis
│              │  Got it    │  sisa layar tetap hidup
│              ╰──────────╯   │
└─────────────────────────────┘
```

First-run tetap overlay penuh (0.2.0). Beacon adalah **lapisan kedua**:
“fitur ini ada, kalau mau.” Bisa auto-hilang setelah 3× dipakai
(nyambung ke sinyal pemakaian di paket 4, tapi Beacon tetap berguna tanpa itu).

```mermaid
flowchart TD
  firstRun["First launch: overlay penuh"] --> done["Tour selesai"]
  done --> beacons["Titik pulse di Search, Sessions, You"]
  beacons --> tap["User tap titik"]
  tap --> whisper["Whisper 1 step"]
  beacons --> ignore["User abaikan: app biasa"]
  whisper --> gone["Titik itu hilang"]
```

### Isi paket

| Masuk | Tidak masuk |
| --- | --- |
| `OvermarkBeacon` / titik pulse | Branching |
| Tap titik → whisper 1 langkah | Elevate + pointer (paket 2) |
| Beberapa beacon bersamaan | Analytics funnel |
| API tampil/sembunyi per `id` | |

**Kebayang suksesnya:** Overmark tidak hanya “onboarding hari pertama”. Jadi
sistem bantuan di produk.

---

## 4. Sopan — “Jangan ajarin orang yang sudah bisa”

**Untuk siapa:** product / growth. User mahir tidak diganggu; user baru tetap
dibimbing; setelah update ada “yang baru”.

### Adegan

1. User baru → first-run lengkap (seperti sekarang).
2. User yang sudah 10× tekan Start → **step Start dilewati**.
3. App update 1.4 menambah tab Sessions → hanya **What's New** 2 step, bukan
   ulang seluruh tour.
4. Tips whisper dan What's New muncul bersamaan → **antrian**, bukan saling
   menimpa (`notShown`).

```
Update 1.4, user lama
┌─────────────────────────────┐
│ ████  Sessions tab  ███████ │
│ ████┌─────────────┐████████ │
│ ████│ Baru di 1.4 │████████ │
│ ████│ Pin sesi    │████████ │
│ ████│  1 / 2      │████████ │
│ ████│     Next    │████████ │
│ ████└─────────────┘████████ │
└─────────────────────────────┘

User yang sudah pin 20×: layar ini tidak muncul.
```

Event ke app (`stepViewed`, `skipped`, `actionMs`) — Overmark tidak mengirim
ke Firebase; kamu yang pasang di callback.

### Isi paket

| Masuk | Tidak masuk |
| --- | --- |
| What's New per `appVersion` | Beacon UI |
| `OvermarkSignal.record('start')` → skip step | Visual bubble |
| Antrian + prioritas tour | Remote CMS |
| `visibleIf` / conditional step | Branching penuh (bisa belakangan) |
| `onEvent(...)` | Resume crash di step N (boleh fase 2) |

**Kebayang suksesnya:** review store tidak lagi “tutorial muncul terus”.
Tour terasa pintar, bukan memaksa.

---

## 5. Tangan — “Ajarin gerakan, bukan cuma tap Next”

**Untuk siapa:** user yang harus *melakukan* sesuatu.
**Rasanya:** 0.2.0 sudah “tap tombol asli”. Paket ini: swipe, ketik, scroll,
lalu pindah halaman.

### Adegan A — ketik di Search

```
┌─────────────────────────────┐
│ ████┌─────────────────┐████ │
│ ████│ 🔍 deep ▌       │████ │  keyboard buka, kartu naik
│ ████└─────────────────┘████ │
│ ████  ╭──────────────╮ ████ │
│ ████  │ Ketik topik, │ ████ │
│ ████  │ min. 3 huruf │ ████ │  Next masih mati
│ ████  │  ░░░ Next    │ ████ │
│ ████  ╰──────────────╯ ████ │
└─────────────────────────────┘
          │
          │ user mengetik "deep"
          ▼
     step maju sendiri
```

### Adegan B — swipe sesi (Sessions)

Kartu: “Geser ke kiri untuk pin.” Jari bayangan mengikuti gerakan. Hole
melebar mengikuti tile yang digeser. Lepas di threshold → `completeAction`.

### Adegan C — ganti tab, lalu highlight

Step 3: “Buka Sessions.” User (atau tour) pindah tab. Scrim tetap. Spotlight
mendarat di item list yang baru di-scroll.

```mermaid
flowchart LR
  tap["Gate tap 0.2.0"] --> type["Ketik"]
  tap --> swipe["Swipe / long-press"]
  tap --> scroll["Scroll sampai bawah"]
  tap --> nav["Pindah route/tab dulu"]
```

### Isi paket

| Masuk | Tidak masuk |
| --- | --- |
| Input gate (TextField) | Beacon |
| Gesture gate + pointer mengikuti jari | What's New |
| Scroll gate | Elevate clone (paket 2, tapi pointer bisa dipinjam) |
| Navigate-then-highlight | Branching graph |
| Timed / auto-advance untuk tip pendek | |

**Kebayang suksesnya:** onboarding checklist, onboarding gestur, onboarding
form — satu API yang sama dengan action gate hari ini.

---

## 6. Rapi — “Tour yang sopan ke TalkBack, Chrome, dialog”

**Untuk siapa:** semua user, terutama TalkBack/VoiceOver, web, dan alur di
dalam modal.
**Rasanya:** tidak “wah visual baru”, tapi tour tidak rusak.

### Adegan

- TalkBack: “Langkah 2 dari 5. Start a session. Tombol Next.” Fokus tidak
  nyasar ke belakang scrim.
- Chrome: kartu `fadeSlide` **tidak blank** di tengah animasi (bug yang
  tercatat sekarang).
- Bottom sheet filter: spotlight menempel di chip di dalam sheet, bukan di
  belakangnya.
- Huruf besar / kontras tinggi: kartu tidak kepotong, hole tidak rapat.

Tidak ada mock “wow” — ini paket kepercayaan. Tanpa ini, paket visual terasa
mahal tapi rapuh.

### Isi paket

| Masuk | Tidak masuk |
| --- | --- |
| Semantics + live region + urutan fokus | Preset neon / confetti |
| Perbaiki teks blank di web | Beacon |
| Overlay di dialog / bottom sheet | What's New |
| High contrast + large text | Capture-mode editor |
| `OvermarkTester` + golden dasar | |

**Kebayang suksesnya:** `flutter test` menutup a11y + visual; demo web tidak
bikin ragu saat rekam GIF.

---

## Paket sampingan (bukan rilis utama)

Tidak perlu dipilih sekarang. Berguna setelah salah satu paket di atas hidup:

- **Studio** — rekam tour dengan tap widget (debug), export snippet,
  kitchen-sink lab, Widgetbook.
- **Remote** — JSON/YAML dari CMS / Remote Config; core tetap zero-dep.
- **Cinema** — iris buka, confetti, morph path organik, twin-compare A/B.
  Cocok digabung ke Bubble nanti, bukan paket pertama.

---

## Pilih dari sini

Kalau hanya **satu** paket:

| Kalau tujuanmu… | Ambil |
| --- | --- |
| README lebih pendek, action gate tidak mudah salah | **DX** |
| GIF pub.dev langsung “ini Overmark” | **Bubble** |
| Overmark hidup setelah hari pertama | **Beacon** |
| Tutorial tidak mengganggu user lama | **Sopan** |
| Onboarding gestur / form / pindah halaman | **Tangan** |
| Stabil di web + screen reader dulu | **Rapi** |

Kalau **dua** yang nyambung:

- **DX + Tangan** — API baru sekaligus gate baru (satu perubahan model step).
- **Bubble + Rapi** — wajah baru yang tidak pecah di web/a11y.
- **Beacon + Sopan** — bantuan menetap + tidak muncul kalau sudah mahir.
- **Sopan + Rapi** — rilis “produk dewasa” tanpa ubah wajah.

Kombinasi yang cenderung berat sekaligus: Bubble + Tangan + Beacon (tiga
sistem visual/interaksi baru). Lebih aman bertahap.

Balas dengan nama paket (boleh 1–2). Setelah itu baru dipecah jadi kerja
implementasi.
