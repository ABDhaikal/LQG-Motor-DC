# LQG-Motor-DC

Kendali posisi motor DC **Quanser QNET DCMCT** dengan LQR, Kalman filter, dan LQG, mulai dari identifikasi parameter sampai pengujian di alat. Tugas mata kuliah Kendali Optimal dan Kokoh.

Tiga skema dibandingkan pada alat yang sama:

| Skema | Isi |
|---|---|
| **LQR** | umpan balik langsung dari encoder dan tacho, tanpa Kalman filter |
| **LQG** | LQR + Kalman filter |
| **LQG + PI LQ** | LQG + integral galat posisi, gainnya dihitung sekaligus lewat Riccati |

**Hasil utama:** LQG + PI LQ paling tepat, dengan galat akhir uji step paling besar 0,46° (LQR 5,96°, LQG 5,10°). LQG menghasilkan tegangan kendali paling halus.

![Perbandingan tiga skema pada uji step](<8. perbaikan tracking (21Des2026)/hasil/grafik per skema/fig_step_komparasi.png>)

## Daftar isi

- [Perangkat](#perangkat)
- [Alur pengerjaan](#alur-pengerjaan)
- [Proses](#proses)
- [Hasil uji di alat](#hasil-uji-di-alat)
- [Kesimpulan](#kesimpulan)
- [Keterbatasan](#keterbatasan)
- [Struktur folder](#struktur-folder)
- [Cara menjalankan](#cara-menjalankan)
- [Referensi](#referensi)

## Perangkat

| Bagian | Keterangan |
|---|---|
| Plant | Quanser QNET DCMCT (motor DC, piringan inersia, encoder, tacho, sensor arus) |
| Akuisisi data | NI ELVIS II+ |
| Kendali waktu nyata | LabVIEW 2018 32-bit, periode sampling 5 ms |
| Desain dan analisis | MATLAB R2026a, Python (grafik dan ringkasan akhir) |
| Batas tegangan motor | ±10 V |

## Alur pengerjaan

```mermaid
flowchart LR
    A[Kalibrasi encoder] --> B[Identifikasi parameter]
    B --> C[Model state space]
    C --> D[LQR]
    D --> E[Kalman filter]
    E --> F[LQG di LabVIEW]
    F --> G[Perbaikan tracking]
    G --> H[Uji alat dan analisis]
```

## Proses

### 1. Identifikasi parameter

| Parameter | Simbol | Nilai | Sumber |
|---|---|---|---|
| Resistansi jangkar | R | 8,67 Ω | Uji 1, rotor ditahan (9 run) |
| Konstanta GGL balik = torsi | Ke = Kt | 0,02974 V·s/rad | Uji 2, tegangan bertingkat (3 run) |
| Gesekan viskos | b | 2,29 × 10⁻⁶ N·m·s/rad | Uji 3, data tunak Uji 2 |
| Gesekan Coulomb | Tc | 1,62 × 10⁻³ N·m (setara 0,47 V) | Uji 3 |
| Konstanta waktu | τ | 0,111 s | Uji 4, respons step (62 step) |
| Inersia total | J | 1,198 × 10⁻⁵ kg·m² | estimasi grey-box |

Encoder dipakai dengan N = 1440 pulsa/putaran. Uji 5 (PRBS) dipakai untuk validasi model dan penalaan Kalman filter.

### 2. Model state space

State $x = [\theta \;\; \omega]^T$ dan input $u = V_m$. Induktansi diabaikan karena jauh lebih cepat daripada dinamika mekanik.

$$
\dot{x} = \begin{bmatrix} 0 & 1 \\ 0 & -8{,}7021 \end{bmatrix} x + \begin{bmatrix} 0 \\ 286{,}21 \end{bmatrix} u
$$

Bentuk diskret dengan ZOH, Ts = 5 ms:

$$
x_{k+1} = \begin{bmatrix} 1 & 0{,}004893 \\ 0 & 0{,}957423 \end{bmatrix} x_k + \begin{bmatrix} 0{,}003526 \\ 1{,}400383 \end{bmatrix} u_k
$$

| Data validasi | Kecocokan (NRMSE) |
|---|---|
| Step Uji 4 | 90,0–96,5 % |
| PRBS Uji 5 (5 run validasi) | 76,4–80,1 % |

![Validasi model dengan data PRBS](<3. penyusunan state space/hasil/grafik_validasi_prbs.png>)

### 3. LQR diskret dan tracking

Bobot dipilih dengan aturan Bryson, dengan batas θmax = 0,5 rad, ωmax = 100 rad/s, dan Vmax = 10 V:

$$
Q = \mathrm{diag}(4,\; 10^{-4}), \qquad R = 0{,}01
$$

Penyelesaian Riccati diskret memberi K = [15,4966 0,3117]. Untuk set point tidak nol, gain umpan majunya sama dengan K₁ (Stengel, Subbab 6.2):

$$
V = 15{,}4966\,r - (15{,}4966\,\theta + 0{,}3117\,\omega)
$$

**Mengapa θmax = 0,5 rad?** Desain awal memakai θmax = π/2 supaya step 90° tidak membuat tegangan saturasi. Di alat, gain sekecil itu tidak mampu melawan gesekan statis sekitar 2 V, sehingga motor macet sebelum mencapai set point. Dengan θmax = 0,5 rad, tegangan saturasi sebentar di awal step 90°, tetapi motor bergerak sampai dekat set point.

### 4. PI LQ (integral galat)

Model ditambah state integral $z_{k+1} = z_k + T_s(\theta_{enc} - r)$ dengan batas zmax = 0,2 rad·s:

$$
V = 16{,}3464\,r - (16{,}3464\,\hat\theta + 0{,}3184\,\hat\omega) - 38{,}503\,z
$$

Integrasi hanya berjalan saat |ω| ≤ 5 rad/s dan dilengkapi anti-windup.

### 5. Kalman filter

Posisi dan kecepatan sama-sama terukur, jadi Kalman filter di sini **bukan** untuk menggantikan sensor yang tidak ada. Fungsinya menggabungkan encoder dan tacho, serta mencegah noise tacho masuk langsung ke tegangan motor.

| Besaran | Nilai | Dasar |
|---|---|---|
| Rn encoder | 1,59 × 10⁻⁶ rad² | kuantisasi encoder |
| Rn tacho | 0,706 (rad/s)² | data rotor ditahan (Uji 1) |
| Qn | 0,0149 V² | ditala pada data PRBS validasi |

$$
M = \begin{bmatrix} 0{,}651084 & 0{,}000155 \\ 68{,}735087 & 0{,}048894 \end{bmatrix}
$$

![Pengaruh Kalman filter saat motor diam](<8. perbaikan tracking (21Des2026)/hasil/tahap6_alasan_kalman_th05.png>)

## Hasil uji di alat

Semua angka di bagian ini berasal dari uji alat tanggal 24-12-2026 dengan desain akhir θmax = 0,5 rad.

### Uji step

Set point 0° → 30° → 90° → 0°, ditahan sekitar 8 s tiap step, 3 run per skema (9 step per skema).

| Metrik | LQR | LQG | LQG + PI LQ |
|---|---|---|---|
| Galat akhir, rata-rata | 2,39° | 1,27° | **0,11°** |
| Galat akhir, terbesar | 5,96° | 5,10° | **0,46°** |
| Overshoot terbesar | 9,9 % | 8,5 % | 8,5 % |
| Step yang menetap dalam ±1° | 2 dari 9 | 6 dari 9 | **8 dari 9** |
| Simpangan baku Vm, 1 s terakhir tiap step | 0,022–0,054 V | **0,001–0,003 V** | 0,002–0,050 V |

### Gangguan tegangan ±3 V

Set point 90°, pulsa sekitar 2 s, 3 run per skema (6 pulsa per skema).

| Metrik | LQR | LQG | LQG + PI LQ |
|---|---|---|---|
| Simpangan terbesar | **17,3°** | 24,4° | 35,9° |
| Galat akhir, rata-rata | 4,21° | 4,66° | **0,08°** |
| Galat akhir, terbesar | 7,56° | 8,88° | **0,23°** |
| Pulih ke pita ±1° | 0 dari 6 | 1 dari 6 | **6 dari 6** (0,12–2,33 s) |

![Perbandingan tiga skema dengan gangguan tegangan](<8. perbaikan tracking (21Des2026)/hasil/grafik per skema/fig_gangguan_komparasi.png>)

### Gangguan tangan

Piringan diputar sekitar 40–57° dari set point 90°, ditahan, lalu dilepas. Satu run per skema, dua arah putaran.

| Metrik | LQR | LQG | LQG + PI LQ |
|---|---|---|---|
| Galat akhir terbesar | 2,69° | 1,09° | **0,00°** |

Karena hanya satu run dan besar putaran tangan tidak sama, hasil ini bersifat pendukung. Galat 0,00° berarti di bawah resolusi encoder (sekitar 0,2°).

![Perbandingan tiga skema dengan gangguan tangan](<8. perbaikan tracking (21Des2026)/hasil/grafik per skema/fig_tangan_komparasi.png>)

### Tambahan: kendali kecepatan

Folder 7 berisi LQG untuk referensi kecepatan (integrator + Kalman tacho). Pada uji 18-12-2026 dengan set point 50, 100, 30, dan −50 rad/s, galat tunaknya di bawah 0,35 rad/s dan overshoot paling besar 7,5 %.

## Kesimpulan

1. Model orde 2 dengan parameter hasil pengukuran cocok 90–96 % pada data step dan 76–80 % pada data PRBS.
2. LQR dan LQG menyisakan galat karena motor berhenti saat tegangan kendali lebih kecil dari gesekan statis. Integral pada PI LQ menghapus galat ini.
3. Kalman filter membuat tegangan kendali saat motor diam jauh lebih halus dibanding LQR yang memakai tacho langsung.
4. **LQG + PI LQ** paling tepat pada ketiga jenis uji. Konsekuensinya, simpangan sesaat waktu diberi gangguan tegangan lebih besar daripada dua skema lain.

## Keterbatasan

- Encoder hanya terbaca jalur A, sehingga arah putar ditentukan dari tanda tacho. Saat motor berbalik arah di dekat set point, bacaan posisi bisa bergeser dari posisi sebenarnya.
- Bacaan encoder dan tacho tidak sepenuhnya konsisten, sehingga encoder dibagi faktor 1,1277.
- Gesekan statis di alat (sekitar 2 V) jauh lebih besar daripada gesekan Coulomb di model (0,47 V), sehingga simulasi lebih optimistis daripada alat.
- LQG + PI LQ bisa berosilasi pelan di sekitar set point akibat gesekan statis (*stick-slip*). Pada uji gangguan tangan, posisinya berayun sekitar ±5° selama kurang lebih 6 s sebelum menetap.
- Pada step 90°, tegangan sempat saturasi 10 V, jadi batas bobot Bryson terlampaui sesaat.
- Loop LabVIEW memakai waktu tunggu biasa, sehingga periode nyatanya sedikit lebih dari 5 ms.

## Struktur folder

| Folder | Isi |
|---|---|
| [`0. kalibrasi encoder N`](<0. kalibrasi encoder N>) | penentuan pulsa encoder per putaran |
| [`2. Identifikasi parameter (4 pengujian)`](<2. Identifikasi parameter (4 pengujian)>) | VI, data mentah, dan hasil Uji 1–5 |
| [`3. penyusunan state space`](<3. penyusunan state space>) | estimasi dan validasi model |
| [`4. penyusunan LQR`](<4. penyusunan LQR>) | desain LQR awal (kontinu) |
| [`5. penyusunan Kalman filter`](<5. penyusunan Kalman filter>) | desain Kalman filter dan simulasi LQG |
| [`6. implementasi LQG LabVIEW`](<6. implementasi LQG LabVIEW>) | uji alat tiga skema dengan desain awal |
| [`7. LQG kecepatan`](<7. LQG kecepatan>) | LQG untuk referensi kecepatan |
| [`8. perbaikan tracking (21Des2026)`](<8. perbaikan tracking (21Des2026)>) | **desain akhir** dan hasil uji yang dirangkum di atas |

Tahap 1 (pemodelan) berupa penurunan persamaan, jadi tidak punya folder sendiri. Tiap folder tahap memiliki `README.txt` dengan catatan yang lebih rinci.

Berkas lain: [presentasi](Template_Presentasi_LQG_Motor_DC.pptx), [versi PDF](<Kel01_penerapan LQG pada motor DC.pdf>), dan [flowchart penelitian](flowchart_penelitian_lqg.drawio.png).

## Cara menjalankan

**Desain di MATLAB.** Perlu Control System Toolbox. Buka folder tiap tahap, lalu jalankan berurutan:

1. `penyusunan_state_space` di folder 3
2. `penyusunan_lqr` di folder 4
3. `penyusunan_kalman` di folder 5
4. `tahap1_lqr_diskret`, `tahap2_tracking_stengel`, `tahap3_kalman`, lalu `tahap4_simulasi_enam_skenario` di folder 8

> **Catatan:** pengaturan bawaan `tahap1_lqr_diskret.m` menghasilkan desain θmax = π/2, bukan desain akhir. Untuk θmax = 0,5 rad, isi `thPaksa = 0.5` di skrip itu. Nilai zmax dipilih otomatis oleh `tahap2_tracking_stengel.m` dan bisa berbeda dari 0,2 rad·s yang dipakai di alat. Gain akhir yang benar-benar diuji ada di [`formula node VI/thetamax 0,5`](<8. perbaikan tracking (21Des2026)/formula node VI/thetamax 0,5>).

**Uji di alat.** Buka VI di `8. perbaikan tracking (21Des2026)/1b. VI thetamax 0,5` dengan LabVIEW 2018, lalu ikuti [panduan uji alat](<8. perbaikan tracking (21Des2026)/panduan_uji_alat.md>).

**Olah data uji.** Perlu Python dengan NumPy dan Matplotlib. Dari folder 8:

```bash
python "hasil/olah_step_th05.py" "2. Data mentah" "hasil"
python "hasil/olah_gangguan_th05.py" "2. Data mentah" "hasil"
```

## Referensi

- R. F. Stengel, *Optimal Control and Estimation*. Dover Publications, 1994.
- A. E. Bryson dan Y.-C. Ho, *Applied Optimal Control*. Hemisphere, 1975.
- Quanser Inc., *QNET DCMCT User Manual*, 2011.

Buku dan manual tidak disertakan di repositori ini karena hak cipta.
