3. PENYUSUNAN STATE SPACE (MATLAB R2026a)

Cara pakai
   Buka MATLAB, pindah ke folder ini, jalankan:  penyusunan_state_space
   Data dibaca langsung dari folder "../2. Identifikasi parameter (4 pengujian)/Pengujian X/2. Data mentah".
   Semua hasil (log, CSV, .mat, grafik) ditulis ke folder "hasil".

Isi
   penyusunan_state_space.m   script utama (langkah A-D di bawah)
   fungsi/
     baca_data.m        baca file .txt LabVIEW (desimal koma atau titik)
     segmen_konstan.m   cari segmen tegangan konstan
     hitung_R.m         Uji 1: R = kemiringan V terhadap i (rotor ditahan, arus dikoreksi tanda & offset)
     hitung_Ke.m        Uji 2: Ke dari fit (Vm - R*i) terhadap omega pada kondisi tunak
     hitung_b_Tc.m      Uji 3: Kt*i = b*omega + Tc*sign(omega) (kuadrat terkecil, dari titik tunak Uji 2)
     hitung_tau.m       Uji 4: tau dari fit orde-1 tiap step non-nol <-> non-nol (fminsearch)
     waktu_seragam.m    sumbu waktu seragam untuk lsim (data uji cepat 25 ms bergeser)
     motor_dc_ss.m      model grey-box (format ODE-file idgrey)
     input_efektif.m    u = Vm - (Tc*R/Kt)*arah putar  (gesekan Coulomb sebagai offset input)
     fit_persen.m       fit NRMSE seperti compare
   hasil/
     log_penyusunan_state_space.txt   keluaran lengkap terakhir
     parameter_identifikasi.csv       R, Ke, Kt, b, Tc, tau, J awal, J grey-box
     R_per_run.csv                    R tiap run Uji 1
     validasi_prbs.csv                fit grey-box dan pembanding per file PRBS
     model_state_space.mat            A, B, C, D, Cfull, sysGrey, sysBB, semua parameter
     grafik_greybox_step_uji4.png     model vs data uji cepat (estimasi J)
     grafik_validasi_step_uji4.png    model vs run1-run3 + U4_validasi (validasi)
     validasi_step_uji4.csv           fit grey-box per file validasi step
     grafik_validasi_prbs.png         model vs data PRBS (validasi)

Langkah
   A. Parameter fisik dari data mentah Uji 1-4 (tidak ada angka hardcode).
   B. Grey-box orde-2, state x = [theta; omega], input u = Vm efektif, output y = omega (tacho):
         A = [0 1; 0 -(b + Kt*Ke/R)/J],   B = [0; Kt/(R*J)],   C = [0 1],   D = 0
      R, Ke, Kt, b tetap; J diestimasi dari data step Uji 4 (output-error).
      * Sejak 17-12-2026: estimasi tau dan J HANYA memakai data uji cepat Uji 4
        (Pengujian 4/2. Data mentah/uji cepat 15Des2026/U4_*.csv, kecuali U4_validasi).
        Data step run1-run3 (uji4_step_*.txt) dan U4_validasi dipakai sebagai validasi.
      L diabaikan (L/R << tau mekanik).
      * System Identification Toolbox TIDAK terpasang di laptop ini, jadi script otomatis memakai
        fminsearch + lsim (Control System Toolbox), setara greyest dengan kriteria output-error.
        Bila toolbox dipasang, script otomatis memakai idgrey + greyest dan ssest.
   C. Validasi pada data PRBS Uji 5 (1 run estimasi + 5 run validasi), fit % NRMSE.
   D. Pembanding black-box orde-2: ARX orde-2 kuadrat terkecil (atau ssest bila toolbox ada),
      diestimasi dari PRBS run 1.

Hasil terakhir (17-12-2026, estimasi dari data uji cepat 15 Des, 62 step)
   R = 8,671 ohm | Ke = Kt = 0,02974 | b = 2,29e-6 | Tc = 1,62e-3 N.m (= 0,473 V offset)
   tau = 0,1111 s (std 0,0091) | J awal = 1,158e-5 | J grey-box = 1,198e-5 kg.m^2
   A = [0 1; 0 -8,7021],  B = [0; 286,21],  C = [0 1],  D = 0
   (konstanta waktu model 0,115 s, gain DC 32,9 rad/s per V)
   Validasi step Uji 4: run1 96,5 %, run2 90,0 %, run3 96,4 %, U4_validasi 90,6 %
   Fit PRBS: grey-box 76,4-80,1 %, ARX orde-2 82,1-83,2 %
   Sebelumnya (16-12-2026, estimasi dari run1-run3): tau = 0,1066 s, J grey-box = 1,207e-5,
   A(2,2) = -8,6395, B(2) = 284,16.

Catatan
   - Untuk LQR/LQG: Cfull = eye(2) bila theta dan omega dianggap terukur. Encoder saat ini hanya
     jalur A (tanpa arah), jadi pengukuran yang andal adalah omega (tacho).
   - Gesekan Coulomb dimodelkan sebagai offset input; pada pengendali nanti bisa dikompensasi
     dengan menambah Tc*R/Kt*sign(omega) ke tegangan perintah (feedforward).
