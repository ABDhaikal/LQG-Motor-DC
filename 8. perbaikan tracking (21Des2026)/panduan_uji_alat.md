> **Pembaruan 24-12-2026:** desain yang dipakai sekarang θmax 0,5. VI ada di `1b. VI thetamax 0,5` (`*_th05.vi`, kanal Dev1), log bernama `uji9_th05_<skema>_<step|gangguan|tangan>_run<N>.txt`. Folder `1. VI` dan log `uji8_` (desain π/2) sudah dihapus dari proyek (25-12-2026), jadi bagian A di bawah hanya catatan lama. Uji tangan: setpoint 90°, putar piringan ±30°, tahan 2 s, lepas, 1 run per skema.

# Panduan uji alat: perbaikan tracking (Stengel), kendali posisi

Tiga skema × 2 kondisi × 3 run = 18 log. Prosedur sama untuk semua skema agar perbandingan setara.

## A. Siapkan VI (sekali saja)

VI salinan sudah ada di `1. VI` (isi masih sama dengan VI 19-12, belum diubah):

| VI salinan | Formula Node yang ditempel |
|---|---|
| `Uji6B_LQR_tracking.vi` | `formula node VI/formula_node_Uji6B_LQR_tracking.txt` |
| `Uji6_LQG_tracking.vi` | `formula node VI/formula_node_Uji6_LQG_tracking.txt` |
| `Uji6A_LQG_PI_tracking.vi` | `formula node VI/formula_node_Uji6A_LQG_PI_tracking.txt` |

Untuk tiap VI:

1. Buka VI salinan di LabVIEW 2018, lalu buka block diagram (Ctrl+E).
2. Klik dalam Formula Node, Ctrl+A, hapus, lalu tempel teks dari file .txt mulai baris `float64 ...` (bagian di bawah garis `-----`).
3. Tambah input gangguan: di front panel buat kontrol numerik **"Gangguan (V)"** (default 0, batas −5 sampai 5). Di block diagram klik kanan tepi kiri Formula Node → Add Input, beri nama `Vg`, sambungkan kontrol tadi.
4. Run arrow tidak boleh patah. Bila patah karena `Vg`, cek ejaan nama input (huruf besar-kecil berpengaruh).
5. Ubah nama file log default di front panel menjadi pola di bagian C, lalu simpan VI (Ctrl+S).
6. Cek cepat: jalankan 3 s dengan setpoint 0, motor harus diam dan Vm sekitar 0 V.

## B. Sebelum tiap sesi

- Piringan inersia terpasang, amplifier ON, gain amplifier dan kalibrasi tacho sama dengan uji 19-12.
- Mulai dari piringan diam di posisi 0 (tanda di piringan). Jangan sentuh piringan selama 1 s pertama (kalibrasi offset tacho).
- Vmax = 10 V di semua VI.

## C. Nama file log

Simpan ke folder `8. perbaikan tracking (21Des2026)\2. Data mentah\` dengan nama:

```
uji9_th05_<skema>_<jenis>_run<N>.txt     skema: LQR | LQG | LQGPI     jenis: step | gangguan | tangan
```

Contoh: `uji9_th05_LQR_step_run1.txt`, `uji9_th05_LQGPI_gangguan_run3.txt`.

## D. Uji tanpa gangguan (jenis = step)

1. Jalankan VI, setpoint 0°. Tunggu 2 s.
2. Setpoint **30°**, tahan **8 s**.
3. Setpoint **90°**, tahan **8 s**.
4. Setpoint **0°**, tahan **8 s**.
5. Stop VI. "Gangguan (V)" tetap 0 sepanjang uji.

## E. Uji dengan gangguan (jenis = gangguan)

1. Jalankan VI, setpoint 0°. Tunggu 2 s, lalu setpoint **90°**, tunggu **5 s**.
2. Ketik **3** di "Gangguan (V)" dan Enter. Tahan sekitar **1 s**, lalu kembalikan ke **0**.
3. Tunggu **4 s**.
4. Ketik **−3**, tahan sekitar **1 s**, lalu kembali ke **0**.
5. Tunggu **4 s**, lalu stop VI.

Lama pulsa tidak harus tepat 1 s. Pulsa yang benar-benar diberikan terekam di kolom 9 log dan dipakai oleh skrip. Jangan menyentuh piringan dengan tangan, karena gangguan sekarang berupa tegangan agar bisa diulang sama persis.

## F. Urutan dan jumlah run

Ulangi D dan E masing-masing **3 run** untuk tiap skema (LQR, LQG, LQGPI). Kembalikan piringan ke 0 sebelum tiap run. Catat kejanggalan (pengaman memutus, suara aneh, kabel tersentuh) di `2. Data mentah\catatan_uji.txt`.

## G. Olah data

Di MATLAB, buka folder `8. perbaikan tracking (21Des2026)` lalu jalankan `tahap6_olah_uji_alat`. Hasilnya:

- `hasil/tahap6_metrik_per_run.csv`: metrik tiap step atau tiap pulsa, per run.
- `hasil/tahap6_ringkasan_vs_simulasi.csv`: nilai terburuk per skenario di alat dibanding simulasi tahap 4.
- `hasil/tahap6_<skema>_<jenis>.png`: grafik semua run.

Skrip sudah diuji dengan log hasil simulasi berformat sama. Data asli belum ada.

## H. Yang diharapkan (simulasi, gesekan statis 0,47 V)

| Skema | Tanpa gangguan | Dengan gangguan ±3 V |
|---|---|---|
| LQR | OS 0 %, galat akhir ±5–6° (gesekan), std Vm diam 0,17 V | simpangan sekitar 28°, galat sisa ±5–6° |
| LQG | OS 0 %, galat akhir ±6°, std Vm diam 0,004 V | simpangan sekitar 43°, galat sisa ±5–6° |
| LQG + integrator | OS ≤ 9 %, galat akhir 0°, pita 1° dalam ±1,6–3 s | simpangan sekitar 45°, pulih ke 1° dalam ±1,3 s |

Bila di alat galat LQR/LQG jauh lebih besar dari angka ini, atau LQG + integrator tidak pernah masuk pita 1°, desain alternatif θmax = 0,5 bisa dicoba (README, bagian alternatif).
