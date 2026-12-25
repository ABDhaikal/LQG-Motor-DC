7. LQG REFERENSI KECEPATAN (LQI + Kalman tacho) -- QNET DCMCT, MATLAB R2026a + LabVIEW 2018 32-bit

Status (18-12-2026) - gain baru 17-12 (K1 = 0,2450, Ki = 5, M = 0,3353)
   Run1 (2. Data mentah/uji7_lqg_kecepatan_2026-12-18_run1_50_100_30_-50.txt), olah: olah_uji7.m
   Hasil: 3. Hasil/uji7_2026-12-18_run1_metrik.csv, _grafik.png, _zoom_step.png
                   OS*     tr       galat tunak   std tacho  std w_hat  std Vm   Vm rata
     0 -> 50       7,2 %  0,041 s  -0,09 rad/s   3,6        1,5        0,35 V   1,98 V
     50 -> 100     7,5 %  0,044 s  -0,19         3,6        1,4        0,34     3,46
     100 -> 30     6,6 %  0,036 s  -0,31         3,5        1,4        0,33     1,28
     30 -> -50     3,8 %  0,042 s  -0,08         3,7        1,6        0,38    -2,03
     -50 -> 0      2,4 %  0,036 s  (1,41)**      0,16       0,06       0,02     0,51
     ** motor diam (encoder tidak berubah), tacho membaca offset -1,4 rad/s setelah berputar; bukan galat nyata.
   Loop 5,32 ms (std 0,72). Pengaman tidak aktif. Dibanding 16-12: OS 0->50 turun 14,2 -> 7,2 %, -50->0 13,5 -> 2,4 %.

   Run2 uji gangguan manual oleh haikal (2. Data mentah/uji7_lqg_kecepatan_2026-12-18_run2_gangguan_50.txt;
   file asli simpanan haikal: "uji dengan gangguan"). Setpoint 50 rad/s. Olah: olah_gangguan_kecepatan_2026_12_18.py
   -> 3. Hasil/uji7_2026-12-18_run2_gangguan_metrik.csv, _grafik_gangguan.png, _gangguan_zoom.png
     G1 rem ringan 0,13 s: turun ke 35,8 rad/s, lonjakan 17,9 %, kembali ke 90 % 0,03 s, masuk +-10 % 0,09 s setelah lepas
     G2 ditahan berhenti 0,3 s: lonjakan 30,9 %, kembali 0,16 s (dilepas perlahan), +-10 % 0,11 s
     G3 ditahan berhenti 0,8 s: lonjakan 25,6 %, kembali 0,04 s, +-10 % 0,08 s
     G4 ditahan berhenti 0,6 s: lonjakan 28,8 %, kembali 0,04 s, +-10 % 0,08 s
   Saat ditahan Vm saturasi 10 V, arus ~1,2-1,5 A, anti-windup membekukan z (pengaman tidak aktif).
   Saat motor berhenti omega estimasi Kalman tetap ~24 rad/s (model mengira motor berputar karena Vm 10 V; tacho hanya
   dikoreksi M = 0,335). z sebelum saturasi turun ke -1,1..-1,6 (normal -0,39), menyebabkan lonjakan 18-31 % setelah lepas.
   Di luar gangguan: galat -0,22 rad/s, std tacho 3,6, std estimasi 1,4, std Vm 0,34 V. Loop 5,32 ms.

   Run3 uji gangguan manual setpoint -50 rad/s (2. Data mentah/uji7_lqg_kecepatan_2026-12-18_run3_gangguan_-50.txt;
   asli: "uji gangguan pake -50"). Olah: python olah_gangguan_kecepatan_2026_12_18.py <file> uji7_2026-12-18_run3
   (besaran dikali -1 supaya arah setpoint positif). 3 gangguan:
     G1 piringan diputar balik 1,6 s (sampai +20 rad/s): lonjakan 21,0 %, masuk +-10 % 0,06 s setelah lepas
     G2 ditahan berhenti 1,0 s: lonjakan 24,0 %, +-10 % 0,07 s
     G3 ditahan berhenti 1,0 s: lonjakan 24,3 %, +-10 % 0,07 s
   Di luar gangguan: galat 0,26 rad/s (|w| sedikit di bawah 50), std tacho 3,5, std estimasi 1,4, std Vm 0,33 V.
   Perilaku simetris dengan run2 (+50): omega estimasi ~23 rad/s saat motor berhenti, z -1,0..-1,2 -> lonjakan.

Status (16-12-2026, gain lama): desain + simulasi selesai; VI diuji di alat (run1), olah: olah_uji7.m
   Run1 (uji7_lqg_kecepatan_2026-12-16_run1_50_100_30_-50.txt), setpoint 0->50->100->30->-50->0 rad/s:
                   OS*     tr      galat tunak   std tacho  std w_hat  std Vm   Vm rata
     0 -> 50      14,2 %  0,038 s  -0,39 rad/s   3,6        1,5        0,36 V   1,86 V
     50 -> 100     6,3 %  0,042 s  -0,21         3,2        1,2        0,29     3,44
     100 -> 30     4,2 %  0,041 s  -0,29         3,8        1,6        0,37     1,27
     30 -> -50     3,0 %  0,047 s  -0,48         3,3        1,3        0,32    -2,15
     -50 -> 0     13,5 %  0,037 s   0,01         0,09       0,03       0,01     0,00
     * dihitung dari tacho dirata-rata 50 ms; riak tacho saat berputar std ~3,5 rad/s sehingga
       waktu tunak pita 5 % tidak bermakna untuk setpoint kecil (pita 2,5 rad/s < riak).
     Galat tunak < 0,5 rad/s (< 1 %), sesuai simulasi. Std Vm 0,3-0,4 V (simulasi LQG 0,27-0,39 V).
     Kalman menurunkan noise omega ~2,5x (std 3,5 -> 1,4 rad/s). Loop rata-rata 5,24 ms. Pengaman tidak aktif.

Isi folder
   desain_lqg_kecepatan.m      desain + simulasi (jalankan dari folder ini; butuh hasil tahap 3 dan 5)
   fungsi/simulasi_kecepatan.m plant nonlinier tahap 4 + LQI + Kalman + noise tacho, ZOH 5 ms, anti-windup
   hasil desain/               log, gain_lqg_kecepatan.mat, pilihan_bobot_lqi.csv, penalaan_Qn_tacho_opsi_terpilih.csv,
                               simulasi_lqg_kecepatan.csv, grafik_pilihan_bobot.png, grafik_simulasi_lqg_kecepatan.png
   1. VI/Uji7_LQG_kecepatan.vi turunan Uji6_LQG.vi (struktur DAQmx, shift register, waktu nyata sama)
   2. Data mentah / 3. Hasil / 4. Dokumentasi   untuk uji di alat

Desain
   Model orde-1 (tahap 3): dw/dt = -8,7021 w + 286,21 u ; diskret 5 ms: w(k+1) = 0,957423 w + 1,400383 u
   LQI: state [w; z], z' = w - r. Bryson Q = diag(1/eMax^2, 1/zMax^2), R = 1/10^2.
   Hukum kendali: e = w_hat - r ; V = -(K1 e + Ki z) ; saturasi +/-10 V ;
                  z += e*Ts, kecuali bila V saturasi dan integrasi memperdalam saturasi (anti-windup).
   Noise tacho: saat diam std 0,84 rad/s (Uji 1), saat berputar std 3,06 rad/s (riak komutasi, Uji 2).
   Untuk kendali kecepatan dipakai Rn = 9,35 (rad/s)^2 (berputar).
   Kalman skalar (tacho saja, G = B): Qn = alfa*9,39 V^2 (residu PRBS tahap 5); syarat kutub estimator
   >= 1,5x kutub kendali tercepat, di dalamnya NIS terdekat ke 1 pada 5 file PRBS validasi.
   Pilihan bobot (grid eMax 20/50/100 x zMax 2/1/0,5/0,2), diuji di plant nonlinier dengan noise:
   dipilih overshoot < 10 %, std Vm tunak < 0,5 V, waktu tunak tercepat.

Hasil terpilih (desain ulang 17-12-2026 dengan model tahap 3 baru)
   eMax = 50 rad/s, zMax = 2 rad:  K1 = 0,2450 V/(rad/s), Ki = 5,0 V/rad, kutub -50,5 dan -28,3 rad/s  (16-12: K1 = 0,2455)
   Kalman: Qn = 0,939 V^2, M = 0,3353, kutub estimator -90 rad/s (1,8x), NIS 1,06
   Simulasi referensi 0 -> 50 -> 100 -> 30 -> -50 rad/s (noise tacho std 3 rad/s):
                         LQG (Kalman)                 tacho mentah (gain sama)
     0 -> 50     OS 6,6 %, tr 0,029 s, std V 0,33   OS 8,4 %, std V 0,88
     50 -> 100   OS 5,4 %, tr 0,034 s, std V 0,39   OS 7,2 %, std V 1,00
     100 -> 30   OS 5,0 %, tr 0,025 s, std V 0,27   OS 3,9 %, std V 0,86
     30 -> -50   OS 3,1 %, tr 0,043 s, std V 0,27   OS 4,1 %, std V 0,75
     Galat tunak rata-rata < 0,5 rad/s (integrator menghapus galat akibat gesekan).
     Kalman menurunkan getaran Vm ~2,7x. Waktu tunak pita 5 % 0,05-0,9 s (ekor lambat kutub -28).

VI Uji7_LQG_kecepatan.vi (Formula Node, tiap 5 ms) -- angka diperbarui 17-12-2026 (nilai 16-12 dalam kurung).
   Run1 di atas dijalankan dengan angka 16-12.
   Isi Formula Node lengkap: 4. Dokumentasi/formula_node_Uji7_LQG_kecepatan_17Des2026.txt
   a. 1 detik pertama: Vm = 0, offset tacho dirata-rata.
   b. w_tach = tacho - offset ;  w_p = 0.957423*w + 1.400383*u_prev  (0.957722, 1.390526)
                                 w = w_p + 0.335267*(w_tach - w_p)  (0.335274)
   c. e = w - r ;  V = -(0.24503*e + 5.0*z)  (0.24549) ; anti-windup ; saturasi +/- Batas Vmax
   d. u_prev = V - 0.473*sign(w) bila |w| > 5 (kompensasi Coulomb di model estimator)
   e. Pengaman: Vm dikunci 0 bila |w_tacho| > 300 rad/s atau |z| > 4 rad (mis. motor tertahan).
   f. Encoder tetap dicatat (arah dari tanda tacho), tidak dipakai untuk kendali.
   State shift register: st[0] w_hat, st[1] z, st[2] u_prev, st[3] theta encoder, st[4] counter lalu,
   st[5] offset tacho, st[6] waktu awal, st[7] arah encoder, st[8] flag pengaman.
   Kolom file: t nyata | setpoint (rad/s) | Vm | i | omega tacho | theta encoder | omega estimasi | z | t nominal

Prosedur uji (setelah haikal siap)
   1. Setpoint 0, Run, tunggu 1 detik.  2. Setpoint 50 rad/s, lalu 100, 30, -50 (jeda beberapa detik).
   3. STOP -> simpan ke "2. Data mentah".  Kecepatan maksimum motor ~330 rad/s pada 10 V.
Catatan: loop nyata rata-rata ~5,25 ms (bisa melambat bila PC sibuk); Ki memakai Ts nominal 5 ms.
