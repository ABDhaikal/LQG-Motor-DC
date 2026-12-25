PENGUJIAN 1 - Resistansi jangkar R (rotor ditahan)  [data diambil rekan, 16-12-2026]

1. VI
   (VI Uji1_R.vi belum disalin ke sini; turunan Uji2_Ke_Kt.vi dengan Vmax = 2 V)

2. Data mentah   9 run: Uji1_R_data_run1..3 (set 1), Uji1_R_set2_run1..3, Uji1_R_set3_run1..3
   Teks dipisah tab, DESIMAL KOMA, tanpa judul kolom:
   t (s) | Vm (V: 0; 0,5; 1; 1,5; 2) | i (A, tanda terbalik, offset ~ -1 mA) | omega tacho (noise) | posisi encoder (rad)

3. Hasil
   uji1_hasil_R.csv   arus tiap tingkat (2/3 akhir segmen, dikoreksi offset 0 V) dan R regresi V-i tiap run
   R = 8,67 +/- 0,82 ohm (9 run), median 8,93 ohm  -> dipakai R = 8,67 ohm
   (dihitung ulang secara independen; sama dengan rangkuman rekan)

4. Dokumentasi
   Rangkuman_Uji1_R.pdf   laporan rekan (prosedur, grafik, analisis)

Catatan: dua run (set2 run2, set3 run2) memberi 7,0-7,5 ohm, kemungkinan karena posisi sikat-komutator.
Beberapa run menunjukkan posisi encoder bergeser hingga ~1,4 rad selama uji (encoder hanya jalur A,
jadi bisa juga getaran kecil saat ditahan tangan); hasil R run tersebut tetap konsisten.
