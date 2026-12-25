PENGUJIAN 2 - Identifikasi Ke/Kt motor DC (QNET DCMCT + NI ELVIS II+, Dev2)

1. VI
   Uji2_Ke_Kt.vi                          VI pengujian (buka di LabVIEW 2018 32-bit)

2. Data mentah  (16-12-2026, tegangan bertingkat 0 -> +8 -> 0 -> -8 -> 0 V, langkah 1 V, sampling 10 ms)
   uji2_data_2026-12-16_run1.txt, _run2.txt, _run3.txt
   Teks dipisah tab, tanpa judul kolom:
   t (s) | Vm (V) | i (A, tanda terbalik dari sensor) | omega tacho (rad/s) | posisi encoder (rad)

3. Hasil
   uji2_hasil_Ke_3run.csv   rata-rata steady-state per tegangan + Ke tiap run
   uji2_grafik_Ke_3run.png  grafik kecepatan 3 run dan fit back-EMF
   uji2_hasil_Ke_run1.csv, _run2.csv, _run3.csv  hasil per run (format sama, Ke fit di baris terakhir)
   uji2_grafik_Ke_run1.png  grafik analisis awal run 1

   Ke = Kt = 0,02972 +/- 0,00003 V.s/rad (R = 8,7 ohm dari manual; hitung ulang setelah Uji 1)

4. Dokumentasi
   Screenshot block diagram & front panel, block diagram beranotasi (.drawio + .png)

Catatan: encoder hanya jalur A (PFI8) yang tersambung; resolusi belum pasti (~1560 vs 2048 pulsa/putaran).

[Update 16-12-2026] Uji 1 selesai: R = 8,67 ohm (bukan 8,7 dari manual). Nilai final semua parameter ada di ../ringkasan_parameter_motor.csv

[Update 16-12-2026] N encoder diputuskan = 1440 pulsa/putaran (lihat ../../0. kalibrasi encoder N).
   VI sudah diubah: pos = th*2*pi/1440. File data mentah lama (kolom 5) masih dihitung dengan 2048.
   File asli TIDAK diubah. Salinan terkoreksi (kolom 5 x 2048/1440 = x1,4222) ada di
   2. Data mentah\terkoreksi N1440\ dengan nama file yang sama.
   Hasil Ke, b, Tc, tau, J tidak terpengaruh karena hanya memakai omega dari tacho.
