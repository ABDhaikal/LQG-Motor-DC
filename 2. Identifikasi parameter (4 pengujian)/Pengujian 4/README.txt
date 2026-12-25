PENGUJIAN 4 - RESPONS STEP (tau, K, J) + UJI CEPAT 15 DES 2026
=================================================================

Struktur folder
---------------
1. VI\
     Uji4_step.vi                 VI LabVIEW perekaman step (run1-run3, 16 Des)
     U4_VI_15Des2026.vi           VI LabVIEW perekaman uji cepat (15 Des)
     Motor Simulation.aliases/.lvlps   file pengaturan proyek LabVIEW (otomatis)

2. Data mentah\
     uji4_step_2026-12-16_run*.txt         data run1-run3 (tab, 5 kolom)
     terkoreksi N1440\                     salinan dengan posisi encoder N = 1440
     uji cepat 15Des2026\                  data uji cepat (CSV, 4 kolom:
                                           t [s], Vm [V], omega [rad/s], i [A])
         U4_ujicepat.csv          0->2->0 V    cek skala, tanda arus, offset, dt
         U4_step_2-4.csv          2<->4 V      estimasi, titik operasi rendah
         U4_step_3-5 ver1.csv     3<->5 V      estimasi, titik operasi tengah
         U4_step_3-5.csv          3<->5 V      ulangan (keterulangan)
         U4_step_4-6.csv          4<->6 V      estimasi, titik operasi atas
         U4_step_neg2-4.csv       -2<->-4 V    arah putar negatif
         U4_validasi.csv          2-6 V acak   validasi saja (tidak untuk estimasi)

3. Hasil\
     uji4_hasil_tau_J_*.csv, uji4_grafik_step_*.png    hasil run1-run3
     uji cepat 15Des2026\        keluaran analisis_U4.m (dibuat saat dijalankan)

4. Dokumentasi\
     Uji 4 - Alasan Pemilihan Angka Percobaan.pdf

5. Program analisis\
     analisis_U4.m               script utama uji cepat (jalankan dari folder ini)
     fungsi\baca_U4.m            baca CSV uji cepat
     fungsi\fit_step_orde1.m     fit tau dan Td satu step (fminsearch)
     fungsi\simulasi_orde1.m     simulasi model orde-1 untuk validasi

Catatan
-------
- "3. penyusunan state space\penyusunan_state_space.m" memakai HANYA data uji
  cepat (U4_*.csv kecuali U4_validasi) untuk estimasi tau dan J. Data run1-run3
  (2. Data mentah\uji4_step_*.txt) dan U4_validasi dipakai sebagai validasi.
- File uji cepat semula tanpa ekstensi; sekarang diberi ekstensi .csv.
  Isinya tidak diubah.
- Dokumen PDF juga menyebut coba1, U4_log_15Des2026.txt, screenshot, dan
  analisis_U4_v2.m; file-file itu belum ada di folder ini.

Hasil terakhir analisis_U4.m (dijalankan 17-12-2026, MATLAB R2026a)
---------------------------------------------------------------------
file                  n step   tau [ms]         K [rad/(V.s)]
U4_step_3-5 ver1      10       109.7 +/-  8.0   32.84 +/- 0.37
U4_step_3-5           10       107.3 +/-  9.6   32.80 +/- 0.24
U4_step_2-4           10       110.6 +/-  6.3   32.29 +/- 0.36
U4_step_4-6           20       111.6 +/-  9.7   32.39 +/- 0.34
U4_step_neg2-4        12       115.1 +/- 10.2   32.76 +/- 0.45
Semua step (62): tau = 111.1 ms, Td = 0.6 ms
Peta statis: w_ss = 32.41*Vm - 11.44 rad/s (zona mati 0.35 V); derau tunak std 3.1 rad/s
Validasi U4_validasi: grey-box fit 92.5 % (RMSE 3.16 rad/s), datasheet fit 88.8 % (RMSE 4.73)
-> sama dengan angka di PDF (92.5 %). Tahap 3 memakai tau ini: J grey-box = 1.198e-5 kg.m^2.
