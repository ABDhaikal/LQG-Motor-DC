# Draf isi slide perbaikan (tahap 7) - bagian desain

Angka dari hasil/log_tahap1..4. Bagian hasil uji alat (slide 42 dst.) diisi setelah uji ulang.

## Slide 2 (latar belakang) - ganti butir ketiga
Lama: "LQR optimal tetapi butuh seluruh state; Kalman filter mengestimasi state dari sensor bernoise"
Baru: "θ dan ω terukur, tetapi tacho bernoise (std 0,84 rad/s) dan encoder kasar tanpa arah. Kalman memadukan
keduanya sehingga noise tidak masuk ke Vm, lalu digabung dengan LQR menjadi LQG."

## Slide 27 (asumsi) - baris "Parameter konstan"
Kolom dampak lama "Alasan memakai Kalman dan menguji gangguan" diganti "Diuji lewat uji gangguan (kekokohan)".

## Slide 30 - LQR diskret, bobot Bryson
- Indeks performa diskret: J = Σ [x(k)ᵀQx(k) + u(k)ᵀRu(k)], x(k+1) = Ad x(k) + Bd u(k), Ts = 5 ms
- Bryson: R = 1/Vmax² = 0,01; Q22 = 1/100²; Q11 = 1/θmax²
- Syarat Bryson untuk tracking: galat awal = besar step, jadi θmax ≥ step terbesar (90° = π/2 rad)

## Slide 31 - Cek θmax (tabel tahap1_pilihan_thetamax.csv)
| θmax (rad) | K diskret | CF·90° (V) | Bryson? |
| 2 | [4,38 0,169] | 6,9 | ya |
| π/2 · dipilih | [5,50 0,187] | 8,6 | ya |
| 1 | [8,34 0,229] | 13,1 | tidak |
| 0,5 (lama) | [15,50 0,312] | 24,3 | tidak |
| 0,2 | [33,4 0,462] | 52,4 | tidak |
| 0,1 | [56,4 0,606] | 88,6 | tidak |
Catatan: desain lama θmax 0,5 dengan K kontinu [20 0,358] meminta 31,4 V pada step 90°, jadi tidak memenuhi.

## Slide 32 - DARE dan gain K
S = AdᵀSAd − AdᵀSBd(BdᵀSBd + R)⁻¹BdᵀSAd + Q ;  K = (BdᵀSBd + R)⁻¹BdᵀSAd = [5,4989 0,18725]
Kutub z = 0,838 ± 0,111j (setara −33,6 ± 26,2j rad/s). K kontinu untuk Q yang sama [6,37 0,205].

## Slide 33 (baru) - Tracking set point tidak nol (Stengel)
[x*; u*] = [Ad − I  Bd; H  0]⁻¹[0; r] → x* = [r; 0], u* = 0
u = u* − K(x − x*) = CF·r − K·x,  CF = B22 + K·B12 = 5,4989
Hukum kendali: V = 5,4989·r − (5,4989·θ + 0,18725·ω)

## Slide 34 - PI LQ (pengganti LQR vs LQI)
z(k+1) = z(k) + Ts(θ − r); Riccati diskret pada [θ; ω; z], Qa = diag(Q, 1/zMax²)
zMax = 0,5 rad·s (CP1·90° = 9,7 V ≤ 10 V): CP = [6,17 0,196], CI = 17,14, CF = 6,17
Integrasi bersyarat |ω| ≤ 5 rad/s (tanpa ini OS 10–12 %)

## Slide 35 (baru, sebelum keteramatan) - Mengapa Kalman
1. Noise tacho langsung masuk ke Vm: simulasi diam std Vm 0,162 V (tanpa Kalman) vs 0,0037 V (dengan Kalman);
   alat 19-12: sampai 2,48 V vs 0,002 V
2. Encoder 0,25° per pulsa dan hanya jalur A: dua sensor dipadukan dengan bobot Rn masing-masing
3. LQG: Kalman estimator varians minimum; prinsip pemisahan memungkinkan K dan M dirancang terpisah

## Slide 38 - gain Kalman baru
Qn = 0,0037 V² (2,5× kutub kendali), M = [0,5343 0,0001; 40,87 0,0189], fit ω dari encoder saja 79,6 %

## Slide 40-41 - tiga skema dan simulasi (tahap4_metrik_enam_skenario.csv)
LQR: V = 5,50·r − (5,50·θenc + 0,187·ωtacho) · LQG: sama dengan x̂ Kalman · LQG + PI: V = 6,17·r − (6,17·θ̂ + 0,196·ω̂) − 17,14·z
Simulasi (Coulomb 0,47 V): LQR/LQG galat 4–6°, LQG + PI galat 0 dalam 0,9–1,6 s; std Vm diam LQR 0,17 V vs LQG 0,004 V
