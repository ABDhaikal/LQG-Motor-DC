5. PENYUSUNAN KALMAN FILTER DAN LQG (MATLAB R2026a)

Cara pakai
   Jalankan dulu tahap 3 dan tahap 4 (butuh model_state_space.mat dan gain_lqr.mat),
   lalu di folder ini:  penyusunan_kalman
   Semua hasil ditulis ke folder "hasil". Tidak butuh System Identification Toolbox;
   Riccati diskret diselesaikan sendiri (dicek sama dengan kalman() bila ada).

Isi
   penyusunan_kalman.m       script utama
   fungsi/
     diskretisasi.m          model diskret ZOH (expm), sama dengan c2d
     hitung_kalman_d.m       gain Kalman tunak (Riccati diskret), bentuk current M dan prediktor L = Ad*M
     jalankan_estimator.m    menjalankan filter pada data terukur (estimasi, inovasi, NIS)
     simulasi_lqg.m          plant nonlinier tahap 4 + sensor realistis + Kalman + K
   Memakai juga: ../3. penyusunan state space/fungsi (baca_data, input_efektif, fit_persen)
                 ../4. penyusunan LQR/fungsi (simulasi_posisi, kinerja)
   hasil/
     log_penyusunan_kalman.txt      keluaran lengkap
     kalman_lqg.mat                 Ad, Bd, M, L, Qn, Rn, K, kappa, dst.
     noise_tacho_uji1.csv           mean dan std tacho tiap file Uji 1
     penalaan_Qn.csv                tabel penalaan Qn
     estimasi_prbs.csv              kinerja estimator pada 6 file PRBS
     simulasi_lqg.csv               perbandingan skenario kendali
     grafik_penalaan_Qn.png, grafik_estimasi_prbs_validasi.png, grafik_simulasi_lqg.png

Langkah dan hasil terakhir (17-12-2026, model tahap 3 baru; nilai 16-12 dalam kurung)
   Model: x = [theta; omega], u = Vm efektif, y = [theta_encoder; omega_tacho], C = eye(2).
   Diskret Ts = 5 ms:  Ad = [1 0,004893; 0 0,957423],  Bd = [0,003526; 1,400383].
   Noise proses masuk lewat input (G = B), satuan V^2.

   1. Rn encoder = kuantisasi (2*pi/1440)^2/12 = 1,59e-6 rad^2 (std 0,07 derajat).
   2. Rn tacho  = varians data Uji 1 (rotor ditahan, 9 file) = 0,706 (rad/s)^2 (std 0,84 rad/s).
      Offset tacho saat diam sekitar -0,6 rad/s -> di LabVIEW kurangi offset yang diukur saat Vm = 0.
   3. Qn awal dari residu model pada PRBS estimasi = 9,39 V^2 (9,51) (sudah dikurangi pengaruh noise tacho).
   4. Penalaan Qn = alfa*Qn_awal pada 5 file PRBS validasi (salinan terkoreksi N1440):
        - validasi silang: estimator yang hanya memakai encoder harus bisa menebak omega tacho
        - syarat: kutub estimator 2-5x lebih cepat dari kutub LQR (-55 rad/s)
      Terpilih Qn = 0,017 V^2: kutub estimator -121 +/- 121j rad/s (2,2x LQR),
      fit omega dari encoder saja 79,4 % (model tahap 3 sendiri 76-80 %).
      Gain (bentuk current):  M = [0,6602 0,0002; 71,47 0,0528]  (praktis sama)
   5. Simulasi step 90 derajat (plant nonlinier, noise sensor):
        LQR state sejati              OS 1,3 %, ts 0,050 s
        Tanpa filter (y langsung)     OS 1,5 %, ts 0,050 s, std Vm tunak 0,29 V (bergetar)
        LQG, encoder berarah          OS 1,2 %, ts 0,051 s, std Vm tunak 0,017 V, galat 0,015 rad (0,9 derajat)
        LQG, encoder jalur A saja     OS 5,8 %, tidak tunak, galat 0,09 rad (5 derajat)
        Tanpa filter, jalur A         OS 10,3 %, tidak tunak, galat 0,14 rad
      Kalman membuat sinyal kendali 16x lebih halus tanpa memperlambat respons.

TEMUAN PENTING (perlu ditulis di laporan)
   a. Encoder (N = 1440) dan tacho tidak konsisten. Sudut encoder / integral omega tacho =
      1,08 (Uji 2/4) sampai 1,12 (PRBS), stabil sepanjang rekaman. Kemungkinan:
        - N sebenarnya ~1560-1620, atau
        - kalibrasi tacho (2987 RPM/V) meleset, atau
        - periode loop LabVIEW sebenarnya > 5 ms (waktu di file = indeks x 5 ms, bukan jam).
      Script membagi encoder dengan kappa = 1,128 agar cocok dengan model (model diidentifikasi dari tacho).
      Uji yang memutuskan: catat waktu nyata tiap iterasi (Tick Count / High Resolution Relative Seconds)
      di VI, atau ukur ulang N dengan memutar motor pelan banyak putaran.
   b. Kecepatan dari selisih encoder sangat bising (setara std ~17 rad/s, galat posisi std 0,06 rad
      saat omega ~120 rad/s). Penyebab paling mungkin jitter waktu loop on-demand (~0,5 ms).
      Galat ini sebanding omega, jadi di sekitar setpoint tinggal kuantisasi; karena itu desain
      Kalman memakai Rn encoder = kuantisasi. Untuk LQG di alat disarankan loop berwaktu tetap
      (Timed Loop atau sampling hardware-timed).
   c. Encoder hanya jalur A: arah putar harus ditebak (tanda omega estimasi / tacho). Saat motor
      berbalik arah di sekitar setpoint tebakan arah salah dan posisi bergeser (~5 derajat di simulasi).
      Untuk LQG posisi yang presisi, jalur B encoder perlu disambungkan (mode kuadratur).
   d. NIS rata-rata ~28 (ideal 2): galat model masih jauh lebih besar dari noise sensor
      (model orde-2 + Coulomb cocok ~78 %). Wajar untuk model sederhana; dicatat sebagai keterbatasan.

Persamaan untuk VI LabVIEW (tiap 5 ms) -- lihat juga akhir log
   ukur     : th_enc = pulsa*2*pi/1440/1.1277 ;  w_tach = tacho - offset_diam
   prediksi : th_p = th + 0.004893*w + 0.003526*u_prev
              w_p  = 0.957423*w + 1.400383*u_prev
   koreksi  : th = th_p + 0.660226*(th_enc - th_p) + 0.000161*(w_tach - w_p)
              w  = w_p  + 71.472649*(th_enc - th_p) + 0.052755*(w_tach - w_p)
   kendali  : V = -(20*(th - r) + 0.3578*w), saturasi +/-10 V
   u_prev   = V - 0.473*sign(w)*(|w| > 5)     (kompensasi Coulomb di model estimator)
