"""Metrik uji gangguan run 18-12-2026 (setpoint 90 derajat, gain 17-12).
Jendela tiap gangguan ditentukan manual dari grafik. Rilis = sampel pertama |d theta/dt| > 150 deg/s
(piringan dilepas, motor kembali); pulih = waktu dari rilis sampai theta encoder tetap dalam +-1 derajat
dari posisi diam akhirnya. Output: 3. Hasil/uji6_2026-12-18_run2_gangguan_metrik.csv"""
import numpy as np, csv, os
here = os.path.dirname(os.path.abspath(__file__))
d = np.loadtxt(os.path.join(here, '2. Data mentah', 'uji6_lqg_2026-12-18_run2_gangguan_setpoint90.txt'))
t, r, V, i, w, te, th, wh = d[:, :8].T
D = 180/np.pi; ted = te*D; R = r[-1]*D
dte = np.gradient(ted, t)
# (jendela tahan tangan, jendela pemulihan, nama)
ev = [(None, (1.0, 2.5), 'step awal 0->90'),
      ((2.6, 4.76), (4.5, 6.8), 'G1 tekan turun'),
      ((6.85, 8.84), (8.84, 9.9), 'G2 tekan turun'),
      ((10.0, 11.54), (11.3, 12.85), 'G3 dorong naik'),
      ((13.0, 14.74), (14.5, 15.5), 'G4 dorong naik'),
      ((15.5, 15.95), (15.85, 17.5), 'G5 tekan turun')]
rows = []
for hold, (a, b), n in ev:
    if hold:
        h = (t >= hold[0]) & (t <= hold[1]); dev = ted[h] - R
        smax = dev[np.argmax(np.abs(dev))]; vmax = np.abs(V[h]).max(); tdur = hold[1] - hold[0]
    else:
        smax = vmax = tdur = np.nan
    k = np.where((t >= a) & (t <= b))[0]
    rel = k[np.argmax(np.abs(dte[k]) > 150)]
    fin = ted[k[-50:]].mean()
    bad = np.where(np.abs(ted[k] - fin) >= 1.0)[0]; s = k[bad[-1]+1]
    rows.append([n, round(t[rel], 3), round(tdur, 2), round(smax, 1), round(vmax, 2), round(t[s]-t[rel], 3),
                 round(fin, 2), round(fin - R, 2), round(V[k[-50:]].mean(), 2), round(wh[k[-50:]].mean(), 2),
                 round(w[k[-50:]].mean(), 2)])
hdr = ['kejadian', 't_rilis_s', 'lama_ditahan_s', 'simpangan_maks_dari_setpoint_deg', 'Vm_maks_saat_ditahan_V',
       'waktu_pulih_1deg_s', 'posisi_diam_deg', 'galat_tunak_deg', 'Vm_tunak_V', 'omega_estimasi_tunak_rad_s', 'omega_tacho_tunak_rad_s']
with open(os.path.join(here, '3. Hasil', 'uji6_2026-12-18_run2_gangguan_metrik.csv'), 'w', newline='') as f:
    c = csv.writer(f); c.writerow(hdr); c.writerows(rows)
for x in rows: print(x)
dt = np.diff(t); print('loop dt rata-rata %.3f ms, std %.3f, maks %.1f' % (dt.mean()*1e3, dt.std()*1e3, dt.max()*1e3))
