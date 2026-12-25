6. IMPLEMENTASI LQG DI LABVIEW (QNET DCMCT + ELVIS II+, LabVIEW 2018 32-bit)

DUA SKEMA UJI POSISI UNTUK PPT (dibuat 18-12-2026, BELUM dijalankan ke motor)
   Uji6_LQG.vi tidak diubah. Dua salinan baru di '1. VI' (kanal, kalibrasi offset 1 s, pengaman,
   dan format log 9 kolom sama persis, jadi olah_uji6.m bisa dipakai dengan namaFile/tagHasil):

   A. Uji6A_LQG_integrator.vi   LQG + integrator (LQI tahap 4 zMax 0,5 + Kalman tahap 5)
        V = -(20,3879*(th_est - r) + 0,3612*w_est + 20*z),   saturasi +/- Vmax
        z += (th_enc - r)*0,005   (integral galat ENCODER = keluaran terukur; bila memakai th_est,
                                   bias estimasi saat diam membuat integrator "puas" padahal posisi meleset)
        Anti-windup seperti Uji7: integrasi ditahan saat V saturasi ke arah yang sama, |z| <= Vmax/20.
        z disimpan di stn[9] (array state jadi 10), direset di detik pertama. z tidak ikut dilog
        (format tetap 9 kolom); bisa dihitung ulang dari kolom 6 dan 2.
        Isi Formula Node: 4. Dokumentasi/formula_node_Uji6A_LQG_integrator.txt
   B. Uji6B_LQR_tanpa_Kalman.vi LQR tanpa Kalman, tanpa integrator
        V = -(20*(th_enc - r) + 0,3578*w_tacho), saturasi +/- Vmax. Arah encoder tetap dari tacho.
        Kolom 7 dan 8 log diisi th_enc dan w_tacho (yang dipakai pengendali), supaya format sama.
        Isi Formula Node: 4. Dokumentasi/formula_node_Uji6B_LQR_tanpa_Kalman.txt
   Error list kedua VI kosong.

   Simulasi sebelum uji: simulasi_dua_skema.m (+ fungsi/simulasi_skema.m, model sensor seperti VI:
   encoder jalur A arah dari tacho deadband 1 rad/s, noise tacho Uji 1, jitter).
   Hasil: 3. Hasil/simulasi dua skema/ (log, CSV metrik, grafik untuk ambang gesekan statis 0,47 V dan 1 V).
   Profil 0 -> 30 -> 90 -> 0 derajat, 4 s per step, galat dari theta encoder (seperti di alat):
     LQG tanpa integrator : OS 1-3 %, galat encoder 0,75-1,75 derajat (alat 18-12: 0,9-2,3)
     A, Ki = 20           : galat encoder 0-0,75 derajat, tetapi turun lambat (2-4 s setelah step)
                            Ki 50 (zMax 0,2) lebih cepat 0,7-2,7 s, OS 6-10 %; Ki 100-200 mulai berosilasi
                            pada ambang gesekan 1 V. VI memakai Ki = 20 sesuai desain tahap 4.
     B, tanpa Kalman      : respons step mirip, tetapi std Vm saat diam ~0,3 V (LQG ~0,02 V) karena
                            noise tacho langsung masuk ke Vm.
   PERINGATAN encoder jalur A: saat motor bergetar dekat diam, arah dari tacho bisa salah tebak sehingga
   posisi SEJATI bergeser dari bacaan encoder (di simulasi: LQG 2-8 derajat, B bisa 10-48 derajat).
   Di alat hal ini tidak terlihat di log. Beri tanda pada piringan dan cocokkan secara visual,
   terutama saat uji B.

   Prosedur uji A: seperti di bawah, tetapi tunggu >= 4 s tiap step (integrator lambat).
   Prosedur uji B: seperti di bawah; motor terdengar/terlihat sedikit bergetar, itu wajar.
   Nama file disarankan: uji6A_lqg_integrator_2026-xx-xx_run1_....txt dan uji6B_lqr_tanpa_kalman_2026-xx-xx_run1_....txt

Status (19-12-2026) - Uji6 LQG tanpa integrator, diulang supaya setara (data 18-12 tetap disimpan)
   Run1 step 0->30->90->0, tahan 8 s: 2. Data mentah/uji6_lqg_2026-12-19_run1_30deg_90deg_0deg_tahan8s.txt
        olah: olah_uji6.m (tagHasil = 'uji6_2026-12-19_run1_tahan8s') -> 3. Hasil/uji6_2026-12-19_run1_tahan8s_*
   Run2 gangguan manual haikal (2 gangguan di tiap setpoint 30/90/0):
        2. Data mentah/uji6_lqg_2026-12-19_run2_gangguan_setpoint30_90_0.txt
        olah: olah_gangguan_umum.m dengan ambang = 8 (galat tunak setelah step 90->0 sudah ~5,5 derajat)
              -> 3. Hasil/uji6_2026-12-19_run2_gangguan_metrik.csv, _grafik_gangguan.png, _gangguan_zoom.png
   Banding step dan gangguan tiga skema sekarang memakai run 19-12 ini.

Status (19-12-2026) - Uji6A LQG + integrator (K = [20,3879 0,3612], Ki = 20)
   Run1 step 0->30->90->0, tahan >= 8 s per step (run pertama dengan tahan ~5 s dihapus atas permintaan haikal):
        2. Data mentah/uji6A_lqg_integrator_2026-12-19_run1_30deg_90deg_0deg_tahan8s.txt
        olah: olah_uji6.m (tagHasil = 'uji6A_2026-12-19_run1_tahan8s') -> 3. Hasil/uji6A_2026-12-19_run1_tahan8s_metrik.csv, _grafik_step.png
        Anti-windup tidak diubah (hanya aktif saat Vs menyentuh +-10 V).
   Run2 gangguan manual haikal (setpoint 0/30/90/0, 2 gangguan tiap setpoint, jeda >= 8 s):
        2. Data mentah/uji6A_lqg_integrator_2026-12-19_run2_gangguan_setpoint30_90_0.txt
        olah: olah_gangguan_umum.m dengan evBuang = 7 (ekor step 90->0) dan evGabung = [8 9]
              -> 3. Hasil/uji6A_2026-12-19_run2_gangguan_metrik.csv, _grafik_gangguan.png, _gangguan_zoom.png
   Banding gangguan tiga skema: banding_tiga_skema_gangguan.m -> 3. Hasil/banding_tiga_skema_gangguan_2026-12-19.csv
   Banding tiga skema (jendela maks 8 s per step): banding_tiga_skema_step.m
        -> 3. Hasil/banding_tiga_skema_step_2026-12-19.csv dan _grafik.png
Status (19-12-2026) - Uji6B LQR tanpa Kalman, tanpa integrator (K = [20 0,3578])
   Run1 step 0->30->90->0: 2. Data mentah/uji6B_lqr_tanpa_kalman_2026-12-19_run1_30deg_90deg_0deg.txt
        olah: olah_uji6.m (namaFile = nama di atas, tagHasil = 'uji6B_2026-12-19_run1')
        hasil: 3. Hasil/uji6B_2026-12-19_run1_metrik.csv, _grafik_step.png;
               banding LQG: 3. Hasil/banding_uji6_LQG_vs_uji6B_LQR_2026-12-19.csv (script banding_uji6_vs_uji6B_2026-12-19.py)
   Run2 gangguan manual haikal, setpoint 30/90/0, 12 gangguan:
        2. Data mentah/uji6B_lqr_tanpa_kalman_2026-12-19_run2_gangguan_setpoint30_90_0.txt
        olah: olah_gangguan_umum.m (default file ini) -> 3. Hasil/uji6B_2026-12-19_run2_gangguan_metrik.csv,
              _grafik_gangguan.png, _gangguan_zoom.png; banding: 3. Hasil/banding_gangguan_LQG_vs_LQR_2026-12-19.csv

Penamaan data mentah (dirapikan 19-12-2026)
   uji6<varian>_<skema>_<yyyy-mm-dd>_run<n>_<isi>.txt   varian: (kosong)=LQG tanpa integrator, A=LQG+integrator,
   B=LQR tanpa Kalman. File tanpa ekstensi yang identik dengan salinan bernama baku dihapus
   ("uji dengan gangguan", "uji lqr tanpa kalman tanpa integrator dengan gangguan").
   "uji gangguan setpoin 0" (16-12, rekaman berbeda dari run3) -> uji6_lqg_2026-12-16_run3_gangguan_setpoint0_percobaan_awal.txt

Status (18-12-2026) - gain baru 17-12 (K = [20 0,3578], M/Ad/Bd model tahap 3 baru)
   Run1 (2. Data mentah/uji6_lqg_2026-12-18_run1_30deg_90deg_0deg.txt), olah: olah_uji6.m
   Hasil: 3. Hasil/uji6_2026-12-18_run1_metrik.csv dan _grafik_step.png. Piringan tidak disentuh.
                       OS      tr       ts 2%     galat tunak    Vm tunak
     0 -> 30 derajat   10,7 %  0,026 s  -         2,3 derajat    -0,47 V
     30 -> 90 derajat  4,8 %   0,027 s  0,062 s   0,9 derajat     0,21 V
     90 -> 0 derajat   1,7 %   0,027 s  0,051 s   1,3 derajat    -0,25 V
   Loop rata-rata 5,35 ms (std 2,3 ms); satu jeda 148 ms di t = 20,7 s (saat tunak, tidak berdampak).
   Tidak ada lepas kendali. Galat tunak tetap karena gesekan statis (Vm tunak < ambang ~1-2 V).
   Hasil run 16-12 (gain lama) tetap ada di folder ini.

   Run2 uji gangguan manual oleh haikal (2. Data mentah/uji6_lqg_2026-12-18_run2_gangguan_setpoint90.txt;
   file asli simpanan haikal "uji dengan gangguan" identik, dihapus 19-12). Setpoint 90 derajat sejak Run. Metrik: olah_gangguan_2026_12_18.py
   -> 3. Hasil/uji6_2026-12-18_run2_gangguan_metrik.csv; grafik: olah_gangguan.m -> uji6_2026-12-18_run2_grafik_gangguan.png
   (label G1-G4 di grafik dari deteksi otomatis, G1 grafik = step awal; nomor di bawah ikut CSV).
     G1 tekan turun  -76,5 derajat ditahan 2,2 s, pulih 0,12 s, diam 85,1 (galat -4,9)
     G2 tekan turun  -88,5 derajat ditahan 2,0 s, pulih 0,10 s, diam 83,8 (galat -6,2)
     G3 dorong naik  +62,5 derajat ditahan 1,5 s, pulih 0,12 s, diam 84,2 (galat -5,8)
     G4 dorong naik  +46,8 derajat ditahan 1,7 s, pulih 0,12 s, diam 92,7 (galat +2,6)
     G5 tekan turun  -20,9 derajat ditahan 0,5 s, pulih 0,03 s, diam 82,7 (galat -7,3)
   Saat ditahan Vm saturasi 10 V, tidak ada lepas kendali, pengaman tidak aktif. Loop 5,32 ms (maks 7 ms).
   Sisa galat 2,6-7,3 derajat (lebih besar dari run 16-12: 0,5-2,6): saat diam omega estimasi Kalman tetap 1-2,4 rad/s
   (tacho ~0), suku 0,3578*omega memotong Vm 0,4-0,9 V sehingga Vm tunak (0,5-1,5 V) tertahan gesekan statis.
   Saran: integrator (LQI) atau Kalman dengan state gangguan input.

Status (16-12-2026, gain lama)
   Run1 (uji6_lqg_2026-12-16_run1_30deg_90deg_lepas.txt):
     - Step 0 -> 30 derajat: posisi 0,522 rad (setpoint 0,524) dalam ~0,07 s, tanpa overshoot,
       galat tunak 0,002 rad (0,1 derajat), Vm tunak ~0,01 V. Sesuai simulasi tahap 5.
     - t ~ 21,7 s piringan digeser tangan (uji gangguan). Tacho benar (+), tetapi omega estimasi
       bertanda (-) -> arah encoder (dulu dari omega estimasi) terbalik -> umpan balik posisi
       berbalik tanda -> motor lepas kendali (Vm 10 V, ~310 rad/s) mulai t ~ 23,3 s sampai STOP.
     - Loop: rata-rata 5,25 ms per iterasi (std 0,65 ms, 3-8 ms; log beresolusi 1 ms).
   Revisi VI setelah run1: arah encoder dari tanda tacho + pengaman (lihat 1.c dan 1.e2).
   Run2 (uji6_lqg_2026-12-16_run2_30deg_90deg.txt, VI revisi, piringan tidak disentuh), olah: olah_uji6.m
                       OS      tr      ts 2%     galat tunak    Vm tunak
     0 -> 30 derajat   19,7 %  0,020 s  -        3,0 derajat    -0,66 V
     30 -> 90 derajat  4,8 %   0,027 s  0,118 s  1,1 derajat    -0,23 V
     Simulasi tahap 5 (90 derajat, encoder berarah): OS 1,8 %, ts 0,051 s, galat 1,6 derajat.
     Galat tunak tertahan gesekan statis: Vm tunak (< 1 V) di bawah ambang mulai berputar (~1-2 V),
     sehingga motor berhenti sebelum setpoint. Perbaikan: integrator (LQI) atau kompensasi gesekan statis.
     Loop: rata-rata 5,25 ms per iterasi (std 0,54 ms). Tidak ada lepas kendali.
   Run3 uji gangguan (uji6_lqg_2026-12-16_run3_gangguan_setpoint0.txt), olah: olah_gangguan.m
     Setpoint 0, piringan digeser/ditahan tangan 4 kali (G1-G4, deteksi |theta|>5 derajat atau |omega|>8 rad/s):
       G1 -49,0 derajat, pulih 0,07 s, diam di  0,5 derajat
       G2 +27,5 derajat, pulih 0,10 s, diam di -0,6 derajat
       G3 +52,3 derajat, pulih 0,08 s, diam di -2,2 derajat
       G4 -87,1 derajat, pulih 0,10 s, diam di -2,6 derajat   (pulih = masuk pita 5 derajat dan bertahan 0,2 s)
     Selama ditahan tangan Vm naik sampai saturasi 10 V; setelah dilepas kembali ke 0 tanpa lepas kendali,
     arah encoder dari tacho bekerja. Sisa galat 0,5-2,6 derajat karena gesekan statis (Vm tunak ~0,6 V).
     Catatan: saat piringan ditahan, omega estimasi bisa berlawanan tanda dengan tacho (model mengira
     motor berputar karena Vm besar) -> alasan arah encoder tidak boleh dari omega estimasi.
     Loop melambat setelah t > 14 s (rata-rata 11,3 ms vs 5,3 ms di awal), kemungkinan beban PC/tampilan.

1. VI
   Uji6_LQG.vi   turunan Uji4_step.vi (kanal DAQmx sama: Dev2/ao0, Dev2/ai0,Dev2/ai4, Dev2/ctr0 Count Edges)
   Perubahan:
     - Kontrol "Setpoint posisi (derajat)" (dulu Tegangan motor Vm). Default 0.
     - Periode sampling default 5 ms (gain didesain untuk Ts = 5 ms).
     - Shift register "st"/"stn" (array 9) menyimpan state antar iterasi:
         st[0] theta estimasi, st[1] omega estimasi, st[2] u_prev (input model),
         st[3] theta encoder terakumulasi, st[4] hitungan counter sebelumnya,
         st[5] offset tacho, st[6] waktu awal, st[7] arah encoder terakhir, st[8] flag pengaman
     - High Resolution Relative Seconds -> input "ts": waktu NYATA tiap iterasi dicatat.
     - Formula Node berisi estimator Kalman + LQR (lihat di bawah).
     - Saat STOP, AO diset 0 V (sama seperti VI sebelumnya), lalu data disimpan ke file pilihan.

   Alur di Formula Node tiap iterasi
     a. it < 200 (1 detik pertama): Vm = 0, offset tacho dirata-rata, estimator direset.
     b. omega tacho = v[1]*2987*2*pi/60 - offset.
     c. Encoder jalur A: delta pulsa sejak iterasi lalu, arah dari tanda omega TACHO
        (|omega_tacho| <= 1 rad/s: arah terakhir dipertahankan). [revisi setelah run1]
        theta_enc += arah * delta * 2*pi/1440/1.1277   (1,1277 = kappa tahap 5)
     (angka d dan e diperbarui 17-12-2026 sesuai model tahap 3 baru; nilai 16-12 dalam kurung.
      Run1-run3 di atas dijalankan dengan angka 16-12.)
     d. Prediksi : th_p = th + 0.004893*w + 0.003526*u_prev          (0.004894, 0.003501)
                   w_p  = 0.957423*w + 1.400383*u_prev               (0.957722, 1.390526)
        Koreksi  : th = th_p + 0.660226*(th_enc - th_p) + 0.000161*(w_tach - w_p)    (0.660211, 0.000161)
                   w  = w_p  + 71.472649*(th_enc - th_p) + 0.052755*(w_tach - w_p)  (71.46856, 0.052732)
     e. Kendali  : Vm = -(20*(th - r) + 0.3578*w), saturasi +/- Batas Vmax (10 V)   (0.3591)
     e2. Pengaman: bila |theta_enc - r| > 6,3 rad (1 putaran) atau |omega_tacho| > 150 rad/s,
        Vm dikunci 0 V sampai VI di-Run ulang. Setpoint jangan diubah > 360 derajat sekaligus.
     f. u_prev   = Vm - 0.473*sign(w) bila |w| > 5 rad/s (kompensasi Coulomb, sama dengan simulasi)

2. Data mentah  (simpan file hasil uji di sini, mis. uji6_lqg_2026-xx-xx_run1_90deg.txt)
   Kolom (tab):
     t nyata (s) | setpoint (rad) | Vm (V) | i (A, tanda terbalik dari sensor) | omega tacho (rad/s)
     | theta encoder (rad, sudah /kappa) | theta estimasi (rad) | omega estimasi (rad/s) | t nominal = it*5 ms (s)
   Selisih kolom 1 dan 9 menunjukkan jitter / keterlambatan loop.

3. Hasil       (diisi setelah uji: overshoot, waktu tunak, galat tunak vs simulasi tahap 5)
4. Dokumentasi block_diagram_Uji6_LQG.jpg (16-12, angka lama), formula_node_Uji6_LQG_17Des2026.txt (isi Formula Node terbaru)

Prosedur uji (setelah haikal siap)
   1. ELVIS + QNET menyala, cek kanal Dev2, Periode sampling = 5, Batas Vmax = 10.
   2. Setpoint = 0, tekan Run. Tunggu 1 detik (kalibrasi offset tacho, motor diam).
   3. Ubah Setpoint, mis. 90 derajat. Posisi diukur relatif terhadap posisi saat Run.
      Mulai dari langkah kecil (mis. 30 derajat) untuk cek arah dulu.
   4. Bila motor berputar terus/menjauh: segera STOP (tanda arah atau skala salah).
   5. STOP -> pilih file di "2. Data mentah".

Catatan / keterbatasan (dari tahap 5)
   - Encoder hanya jalur A: saat motor berbalik di sekitar setpoint arah bisa salah tebak,
     posisi bisa bergeser beberapa derajat (simulasi ~5 derajat). Solusi: sambungkan jalur B.
   - Loop on-demand (Wait), bukan Timed Loop. Waktu nyata dicatat supaya jitter bisa dicek.
     Bila jitter besar, gain Ad/Bd yang dihitung untuk 5 ms kurang tepat.
   - Skala encoder/tacho: dipakai kappa = 1,1277. Bila N encoder diukur ulang, ganti angka
     1440 dan 1.1277 di baris theta encoder pada Formula Node.
   - Gain K, M, Ad, Bd ditulis langsung di Formula Node. Bila tahap 4/5 dihitung ulang,
     salin angka baru dari akhir 5. penyusunan Kalman filter/hasil/log_penyusunan_kalman.txt.
