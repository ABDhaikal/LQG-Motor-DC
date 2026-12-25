PEMBARUAN 24-12-2026 (desain final thetamax 0,5)
- Desain pi/2 gagal di alat (gesekan statis ~2 V, LQR/LQG macet). Dipilih thMax = 0,5:
  K = [15,4966 0,3117], C_F = K1 = 15,4966; PI LQ zMax 0,2: CP = [16,3464 0,3184], CI = 38,503;
  Kalman Qn = 0,0149, M = [0,651084 0,000155; 68,735087 0,048894].
- VI: "1b. VI thetamax 0,5\*_th05.vi" (Dev1). Formula Node: "formula node VI\thetamax 0,5".
- Log: "2. Data mentah\uji9_th05_<LQR|LQG|LQGPI>_<step|gangguan|tangan>_runN.txt".
- Hasil untuk slide: hasil\tahap6_<step|gangguan|tangan>_th05_* (dibuat olah_*_th05.py).
- Gambar persamaan thetamax 0,5: "gambar persamaan\persamaan_*_th05.png" (persamaan_stengel_th05.drawio).
- File desain pi/2 (folder "1. VI", Formula Node pi/2, log uji8_, ringkasan step pi/2) dipindah ke
  "0. arsip (tidak dipresentasikan)". Uraian di bawah ini adalah catatan 21-12 (desain pi/2).

8. PERBAIKAN TRACKING LQR / LQG POSISI (21-12-2026)
Koreksi dosen setelah presentasi: (1) tracking harus dirancang berbasis tracking (Stengel, Optimal Control
and Estimation: set point tidak nol, gain umpan maju CF), (2) LQR dirancang diskret, (3) cek theta max,
(4) alasan memakai Kalman diperbaiki. Cakupan: kendali posisi saja, 3 skema x tanpa/dengan gangguan.
File lama di folder 3-6 TIDAK diubah. Semua hasil baru ada di folder ini.

Cara pakai (MATLAB, dari folder ini, berurutan; juga sudah dijalankan di GNU Octave 8.4):
   tahap1_lqr_diskret            -> hasil/tahap1_*   (butuh ../3. penyusunan state space/hasil/model_state_space.mat)
   tahap2_tracking_stengel       -> hasil/tahap2_*
   tahap3_kalman                 -> hasil/tahap3_*   (butuh ../5. penyusunan Kalman filter/hasil/kalman_lqg.mat
                                                       dan ../2. .../Pengujian 5 (PRBS)/2. Data mentah/terkoreksi N1440)
   tahap4_simulasi_enam_skenario -> hasil/tahap4_*
   Formula Node baru untuk 3 VI  -> formula node VI/*.txt (tahap 5)

TAHAP 1 - LQR diskret dan theta max
   Bryson: Q = diag(1/thMax^2, 1/100^2), R = 1/10^2. K dihitung dengan DARE (dlqr) pada Ad, Bd (Ts 5 ms).
   Cek desain lama: thMax 0,5 rad TIDAK memenuhi Bryson untuk step uji 90 derajat (1,57 rad = 3,1 x thMax),
   perintah awal CF*r = 20*1,57 = 31,4 V > 10 V -> Vm saturasi, asumsi R = 1/Vmax^2 dilanggar.
   Spesifikasi: S1 tanpa saturasi pada step 90 derajat, S2 OS <= 5 %, S3 thMax terkecil yang lolos.
   DIPILIH thMax = pi/2 rad (= step terbesar), Q = diag(0,4053, 1e-4), R = 0,01:
      K diskret = [5,4989  0,18725], kutub z = 0,8379 +/- 0,1106j (setara -33,6 +/- 26,2j rad/s)
      CF*90 derajat = 8,64 V (tanpa saturasi).
   Pembanding: K kontinu untuk thMax 0,5 = [20 0,3578], K diskret = [15,50 0,3117] (22 % lebih kecil).

TAHAP 2 - Tracking set point tidak nol (Stengel) dan PI LQ
   [x*; u*] = [Ad - I, Bd; H, 0]^-1 [0; r] -> B12 = [1; 0], B22 = 0 -> CF = B22 + K*B12 = K1 = 5,4989
   Hukum kendali LQR dan LQG:  V = 5,4989*r - (5,4989*theta + 0,18725*omega)
   (Cek: LQ tracker tunak dengan bobot galat keluaran memberi F = K1 juga.)
   PI LQ: z(k+1) = z(k) + Ts*(theta_enc - r), Riccati diskret pada [theta; omega; z], zMax disapu.
   Integrasi bersyarat: z hanya diintegrasikan bila |omega| <= 5 rad/s (tanpa ini OS 10-12 %).
   S1 juga berlaku (CP1*90 derajat <= 10 V) -> DIPILIH zMax = 0,5 rad.s:
      CP = [6,1715  0,19639], CI = 17,1445, CF = 6,1715, kutub z = 0,838 +/- 0,111j dan 0,9844 (-3,1 rad/s)
      V = 6,1715*r - (6,1715*theta + 0,19639*omega) - 17,1445*z

TAHAP 3 - Kalman filter
   Rn, Qn awal, kappa dari tahap 5 (tidak diubah). Qn ditala ulang untuk kutub kendali baru (2-5x, fit omega
   terbaik pada 5 PRBS validasi): Qn = 0,0037 V^2, kutub estimator -83,5 +/- 83,2j rad/s (2,5x),
   M = [0,534260 0,000092; 40,867381 0,018924], fit omega dari encoder saja 79,6 %.
   Prinsip pemisahan dicek: eig sistem LQG gabungan = kutub LQR U kutub estimator.
   ALASAN KALMAN (pengganti slide 2/27): theta dan omega sama-sama terukur, jadi Kalman BUKAN karena state
   tidak terukur. Alasannya: noise tacho masuk langsung ke Vm (simulasi diam: std Vm 0,162 V tanpa Kalman vs
   0,0037 V dengan Kalman; alat 19-12: sampai 2,48 V vs 0,002 V), encoder kasar 0,25 derajat dan tanpa arah
   sehingga dua sensor perlu dipadukan, dan Kalman adalah estimator varians minimum dalam kerangka LQG.

TAHAP 4 - Simulasi 6 skenario (hasil/tahap4_metrik_enam_skenario.csv, grafik tahap4_*.png)
   Gesekan Coulomb 0,47 V:
     LQR          tanpa gangguan: OS 0 %, galat akhir 4-6 derajat (tertahan gesekan, gain kecil)
     LQG          tanpa gangguan: OS 0 %, galat 4-6 derajat, std Vm diam 0,004 V
     LQG + PI     tanpa gangguan: OS 0-8,8 %, galat 0, masuk pita 1 derajat 0,9-1,6 s
     gangguan +/-3 V: LQR/LQG galat sisa 5-6 derajat; LQG + PI pulih ke pita 1 derajat 0,9-1,3 s
   Ambang gesekan statis 1 V: LQG + PI tidak lagi menutup galat (sisa 1,5-5 derajat, berburu kecil).
   CATATAN JUJUR: dibanding desain lama (thMax 0,5, saturasi), desain thMax = pi/2 memenuhi Bryson tetapi
   lebih lambat dan galat gesekan lebih besar. Varian thMax = 0,5 (isi thPaksa = 0.5 di tahap1) memberi:
     K = [15,4966 0,31169], CF = 15,4966; PI LQ zMax 0,05: CP = [18,8278 0,33712], CI = 151,33;
     Kalman Qn 0,0149, M = [0,651084 0,000155; 68,735087 0,048894]; galat LQR/LQG 0,5-2 derajat,
     LQG + PI masuk pita 1 derajat 0,3-0,4 s. Saturasi ~15 ms di awal step 90 derajat harus dibahas.

TAHAP 5 - Formula Node (formula node VI/)
   Salin VI 19-12 ke nama baru, ganti isi Formula Node dengan teks di file .txt:
     Uji6B_LQR_tanpa_Kalman.vi -> Uji6B_LQR_tracking.vi     formula_node_Uji6B_LQR_tracking.txt
     Uji6_LQG.vi               -> Uji6_LQG_tracking.vi      formula_node_Uji6_LQG_tracking.txt
     Uji6A_LQG_integrator.vi   -> Uji6A_LQG_PI_tracking.vi  formula_node_Uji6A_LQG_PI_tracking.txt
   Opsional: kontrol "Gangguan (V)" -> input Formula Node bernama Vg (gangguan tegangan yang sama untuk ketiga
   skema, mis. +3 V selama 1 s lalu -3 V). Log tetap 9 kolom; kolom Vm = keluaran pengendali tanpa gangguan.

TAHAP 6 - Uji alat (dilakukan tim)
   Protokol sama untuk ketiga skema: setpoint 0 -> 30 -> 90 -> 0 derajat, tahan 8 s tiap step, 3 run.
   Gangguan: setpoint 90 derajat, Vg +3 V 1 s, tunggu 4 s, Vg -3 V 1 s (atau tangan, jumlah dan setpoint sama).
   Olah dengan ../6. implementasi LQG LabVIEW/olah_uji6.m dan olah_gangguan_umum.m.

TAHAP 6 (persiapan uji alat, 21-12-2026)
- 1. VI\ : salinan VI 19-12 dengan nama baru (isi belum diubah). Tempel Formula Node dari "formula node VI".
- Formula Node: kolom 9 log kini = tegangan gangguan Vg yang diberikan (untuk deteksi pulsa).
- panduan_uji_alat.md : prosedur 6 skenario x 3 run, nama file log, protokol gangguan +-3 V dari VI.
- tahap6_olah_uji_alat.m : olah log "2. Data mentah\uji8_<LQR|LQG|LQGPI>_<step|gangguan>_runN.txt",
  tulis hasil\tahap6_metrik_per_run.csv, hasil\tahap6_ringkasan_vs_simulasi.csv, grafik tahap6_*.png.
  Diuji dengan log hasil simulasi berformat sama (bukan data alat).
