PENGUJIAN 5 - PRBS untuk identifikasi black-box (QNET DCMCT + NI ELVIS II+, Dev2)

1. VI
   Uji5_PRBS.vi   turunan Uji4_step.vi (buka di LabVIEW 2018 32-bit).
   Vm tidak lagi diketik manual, tetapi dibangkitkan PRBS di Formula Node:
     - 0 V selama 1 s pertama, lalu PRBS selama "durasi", lalu kembali 0 V.
     - LFSR 9-bit (x^9 + x^5 + 1), panjang maksimal 511 bit, dihitung dari nomor bit k = floor((t-1)/Tb).
     - bit 1 -> Vm = Vhi, bit 0 -> Vm = Vlo. Tetap dibatasi +/- Vmax.
   Kontrol (default):  Vhi 6 V | Vlo 2 V | lama 1 bit Tb 30 ms | durasi 25 s | seed 1 (1-510) | sampling 5 ms
   VI TIDAK berhenti sendiri: setelah Waktu > durasi + 1 s (motor sudah 0 V), tekan STOP lalu simpan file.

2. Data mentah   (16-12-2026, default 2/6 V, Tb 30 ms, durasi 25 s, sampling 5 ms)
   uji5_prbs_2026-12-16_run1_seed1_estimasi.txt   untuk estimasi model
   uji5_prbs_2026-12-16_run2_seed77_validasi.txt   validasi 1 (urutan bit berbeda)
   uji5_prbs_2026-12-16_run3_seed150_validasi.txt  validasi 2
   uji5_prbs_2026-12-16_run4_seed333_validasi.txt  validasi 3
   uji5_prbs_2026-12-16_run5_seed205_validasi.txt  validasi 4
   uji5_prbs_2026-12-16_run6_seed444_validasi.txt  validasi 5
   Format sama dengan Uji 2/4, teks dipisah tab:
   t (s) | Vm (V) | i (A, tanda terbalik) | omega tacho (rad/s) | posisi encoder (rad)

3. Hasil
   uji5_grafik_prbs.png        omega terukur vs model fisik dari Uji 2-4 (simulasi), semua run
   uji5_ringkasan_prbs.csv     ringkasan tiap run + nilai fit (NRMSE) model fisik: ~78% semua run

4. Dokumentasi
   Uji5_PRBS_block_diagram.jpg       screenshot block diagram
   Uji5_PRBS_pratinjau_sinyal.png    pratinjau sinyal Vm dari default (dihitung ulang di Python, periode 511 bit = 15,3 s)

Catatan:
- Level 2-6 V dipilih supaya motor tidak berhenti (ambang mulai berputar ~1-2 V), jadi gesekan statis tidak mengganggu.
- Tb 30 ms ~ tau/3,5 (tau ~ 0,107 s), cukup untuk merangsang dinamika hingga ~5 Hz.
- Sampling jangan di bawah ~4 ms: loop on-demand nyata ~3,2 ms per iterasi.

[Update 16-12-2026] N encoder diputuskan = 1440 pulsa/putaran (lihat ../../0. kalibrasi encoder N).
   VI sudah diubah: pos = th*2*pi/1440. File data mentah lama (kolom 5) masih dihitung dengan 2048.
   File asli TIDAK diubah. Salinan terkoreksi (kolom 5 x 2048/1440 = x1,4222) ada di
   2. Data mentah\terkoreksi N1440\ dengan nama file yang sama.
   Hasil Ke, b, Tc, tau, J tidak terpengaruh karena hanya memakai omega dari tacho.
