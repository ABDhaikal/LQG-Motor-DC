4. PENYUSUNAN KENDALI LQR (MATLAB R2026a)

Cara pakai
   Jalankan dulu tahap 3 (agar ada ../3. penyusunan state space/hasil/model_state_space.mat),
   lalu di folder ini:  penyusunan_lqr
   Semua hasil ditulis ke folder "hasil".

Isi
   penyusunan_lqr.m        script utama
   fungsi/
     hitung_lqr.m          K = lqr(A,B,Q,R); bila Control System Toolbox tidak ada, Riccati
                           diselesaikan sendiri (Schur matriks Hamiltonian)
     simulasi_posisi.m     simulasi plant NONLINIER (gesekan Coulomb + statis, saturasi +/-Vmax)
                           dengan pengendali digital ZOH 5 ms (sama dengan sampling VI)
     kinerja.m             overshoot, waktu naik, waktu tunak 2 %, galat tunak, IAE, |u| maks
   hasil/
     log_penyusunan_lqr.txt     keluaran lengkap
     perbandingan_QR.csv        5 pilihan bobot Q dan metriknya
     gain_lqr.mat               K terpilih, Q, R, varian LQI (KI, Ki), A, B, parameter
     grafik_perbandingan_QR.png respons step 90 derajat untuk tiap pilihan Q
     grafik_LQR_vs_LQI.png      opsi terpilih: model linier vs dengan gesekan, LQR vs LQI

Desain
   State x = [theta; omega], u = Vm.  Hukum kendali u = -K (x - [r; 0]), saturasi +/-10 V.
   Keterkendalian: rank [B AB] = 2 -> terkendali.
   Bobot Bryson: Q = diag(1/thetaMax^2, 1/omegaMax^2), R = 1/umax^2, omegaMax = 100 rad/s, umax = 10 V.
   thetaMax dicoba 2; 1; 0,5; 0,2; 0,1 rad. Dipilih otomatis: waktu tunak tercepat dengan overshoot < 5 %.

Hasil terakhir (17-12-2026, model tahap 3 baru), referensi step 90 derajat
   Terpilih thetaMax = 0,5 rad:  Q = diag(4, 1e-4), R = 0,01
      K = [20,000  0,3578]   kutub loop tertutup -55,6 (ganda)   (16-12: K2 = 0,3591, kutub -55,3)
      Dengan gesekan Coulomb: overshoot 1,3 %, waktu naik 0,031 s, waktu tunak 0,050 s,
      galat tunak 0,0026 rad (0,15 derajat), tegangan sempat saturasi 10 V di awal.
   Q lebih besar (thetaMax 0,2 / 0,1) -> lebih cepat sedikit tapi overshoot 8-19 %.
   Q lebih kecil (thetaMax 2) -> galat tunak 0,022 rad karena gesekan statis.
   Varian LQI (integrator, zMax = 0,5 rad.s): K = [20,39 0,3612], Ki = 20, tidak memperbaiki hasil di simulasi
   (gesekan statis menahan motor, integrator lambat) -> cukup LQR tanpa integrator.

Catatan untuk tahap berikutnya (Kalman / LQG)
   - Hukum kendali butuh theta dan omega. omega dari tacho; theta dari encoder yang saat ini
     hanya jalur A (tanpa arah). Kalman filter di tahap 5 akan mengestimasi state dari pengukuran.
   - Pengendali disimulasikan diskret 5 ms (ZOH); diskretisasi formal (c2d / dlqr) di tahap 6.
