0. KALIBRASI ENCODER N (pulsa jalur A per putaran)

Tujuan
   Mencari N untuk mengubah pulsa encoder menjadi sudut: theta = pulsa * 2*pi / N.
   Dari data Uji 2/4 diperkirakan N ~ 1560 (dibanding tacho), sedangkan VI Uji 2/4/5 memakai 2048.

1. VI
   Uji0_kalibrasi_N.vi   (LabVIEW 2018 32-bit)
     - DAQmx CI Count Edges pada Dev2/ctr0 (sumber default PFI8 = jalur A encoder QNET), tepi naik.
     - Loop 50 ms: tampilkan Jumlah pulsa (live) dan N = Jumlah pulsa / Jumlah putaran.
     - STOP: task ditutup, lalu satu baris disimpan (append) ke file pilihan:
         Jumlah pulsa | Jumlah putaran | N      (teks dipisah tab)
     - VI ini TIDAK memakai AO, jadi motor tidak diberi tegangan.
     - Hitungan mulai dari 0 setiap kali Run (tidak perlu tombol reset).

2. Data mentah
   Simpan hasil di sini, mis. kalibrasi_N.txt (pilih file yang sama tiap percobaan supaya baris bertambah).

3. Hasil
   (diisi setelah uji: rata-rata N dari 3 percobaan)

Prosedur
   1. Tandai piringan dan board dengan spidol/selotip sebagai titik nol.
   2. Buka VI, cek Kanal = Dev2/ctr0 dan Jumlah putaran = 10, tekan Run (Jumlah pulsa = 0).
   3. Putar piringan dengan tangan tepat 10 putaran penuh sampai tanda sejajar lagi.
      Putar satu arah saja (Count Edges tidak tahu arah; putaran balik ikut terhitung).
   4. Baca N, tekan STOP, simpan ke 2. Data mentah\kalibrasi_N.txt.
   5. Ulangi 2-3 kali. N biasanya mendekati angka bulat (mis. 512, 1024, 2048).

KEPUTUSAN (16-12-2026)
   N = 1440 pulsa/putaran (jalur A, tepi naik) dipakai untuk semua pengujian.
   - Percobaan tangan run1 memberi 1474,2. Pemutaran tangan kemungkinan kurang tepat,
     jadi dipilih angka bulat terdekat yang wajar, 1440.
   - Perbandingan encoder vs tacho dari data Uji 2/4 memberi ~1560 (bisa juga karena kalibrasi tacho).
   - VI Uji2_Ke_Kt, Uji4_step, Uji5_PRBS sudah diubah ke pos = th*2*pi/1440.
   - Data lama (dihitung dengan 2048) dikoreksi x 2048/1440 di subfolder "terkoreksi N1440".
