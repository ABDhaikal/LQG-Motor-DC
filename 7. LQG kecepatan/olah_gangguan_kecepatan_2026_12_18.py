"""Olah uji gangguan LQG kecepatan 18-12-2026 (setpoint 50 rad/s, piringan direm/ditahan tangan).
Deteksi gangguan: tacho dirata-rata 50 ms (10 sampel) turun di bawah 0,8*setpoint; kejadian digabung bila jeda < 0,3 s.
Lepas = sampel terakhir kejadian (tacho rata-rata naik lagi melewati 0,8*setpoint).
Pulih dihitung dua cara:
  t_kembali = dari lepas tangan (sampel terakhir < 0,2*setpoint, atau titik terendah) sampai >= 0,9*setpoint
  t_tunak   = dari lepas sampai tacho rata-rata tetap dalam +-10 % setpoint selama sisa jendela 1 s
Output: 3. Hasil/uji7_2026-12-18_run2_gangguan_metrik.csv dan _grafik_gangguan.png"""
import os, sys, csv, numpy as np
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
here = os.path.dirname(os.path.abspath(__file__))
# pakai: python olah_gangguan_kecepatan_2026_12_18.py [namaFile] [tagHasil]
namaFile = sys.argv[1] if len(sys.argv) > 1 else 'uji7_lqg_kecepatan_2026-12-18_run2_gangguan_50.txt'
tag = sys.argv[2] if len(sys.argv) > 2 else 'uji7_2026-12-18_run2'
d = np.loadtxt(os.path.join(here, '2. Data mentah', namaFile))
d = d[:-1]                                     # sampel terakhir saat STOP ditekan
t, r, V, i, w, te, wh, z = d[:, :8].T
vals, cnt = np.unique(d[:, 1][d[:, 1] != 0], return_counts=True)
R = float(vals[np.argmax(cnt)])                 # setpoint gangguan (boleh negatif)
sg = np.sign(R); w = sg*w; wh = sg*wh; V = sg*V; z = sg*z; i = sg*i; r = sg*r; R = abs(R)   # dihitung pada arah setpoint
wm = np.convolve(w, np.ones(10)/10, 'same')
aktif = (r == R) & (wm < 0.8*R) & (t > t[np.argmax(r == R)] + 0.3) & (t < t[-1] - 0.1)   # buang tepi rata-rata
idx = np.where(aktif)[0]
ev = []
for k in idx:
    if ev and t[k] - t[ev[-1][1]] < 0.3: ev[-1][1] = k
    else: ev.append([k, k])
rows = []
for n, (a, b) in enumerate(ev, 1):
    a0 = max(a - 40, 0)
    kmin = a0 + np.argmin(wm[a0:b+1])
    win = np.where((t > t[b]) & (t <= t[b] + 1.0))[0]
    low = np.where(wm[a:b+1] < 0.2*R)[0]
    krel = a + low[-1] if len(low) else kmin         # lepas tangan: sampel terakhir < 20 % setpoint (atau titik terendah)
    kb = np.where(wm[krel:] >= 0.9*R)[0]; t_kembali = t[krel + kb[0]] - t[krel]
    sk = np.abs(wm[a:b+1]) < 2
    wh_stall = wh[a:b+1][sk].mean() if sk.any() else np.nan
    luar = np.where(np.abs(wm[win] - R) > 0.1*R)[0]
    t_tunak = (t[win[luar[-1]+1]] - t[b]) if len(luar) else 0.0
    henti = t[b] - t[a]                         # lama di bawah 0,8 setpoint
    stall = np.sum(np.abs(wm[a:b+1]) < 2) * np.mean(np.diff(t))
    rows.append([f'G{n}', round(t[a], 3), round(henti, 3), round(stall, 3), round(wm[kmin], 1), round(np.abs(V[a:b+1]).max(), 2),
                 round(np.abs(i[a:b+1]).max(), 3), round(wh_stall, 1), round(wm[win].max(), 1),
                 round((wm[win].max()/R - 1)*100, 1), round(t_kembali, 3), round(t_tunak, 3), round(z[a:b+1].min(), 2)])
tun = (r == R) & ~np.any([(t >= t[a] - 0.2) & (t <= t[b] + 1.0) for a, b in ev], axis=0) & (t > t[np.argmax(r == R)] + 1)
hdr = ['gangguan', 't_mulai_s', 'lama_di_bawah_80persen_s', 'lama_motor_berhenti_s', 'omega_min_rad_s', 'Vm_maks_V',
       'arus_maks_A', 'omega_estimasi_rata_saat_motor_berhenti', 'omega_puncak_setelah_lepas', 'lonjakan_persen',
       't_kembali_90persen_setelah_lepas_s', 't_tunak_10persen_setelah_lepas_s', 'z_min_rad']
with open(os.path.join(here, '3. Hasil', tag + '_gangguan_metrik.csv'), 'w', newline='') as f:
    c = csv.writer(f); c.writerows([hdr] + rows)
    c.writerow([]); c.writerow(['tunak tanpa gangguan', 'galat rata-rata rad/s', round(R - w[tun].mean(), 3), 'std tacho', round(w[tun].std(), 2),
                                'std estimasi', round(wh[tun].std(), 2), 'std Vm', round(V[tun].std(), 3), 'Vm rata', round(V[tun].mean(), 2)])
for x in [hdr] + rows: print(x)
print('tunak: galat %.3f, std tacho %.2f, std wh %.2f, std V %.3f, V %.2f' % (R - w[tun].mean(), w[tun].std(), wh[tun].std(), V[tun].std(), V[tun].mean()))
dt = np.diff(t); print('loop %.3f ms std %.3f maks %.1f' % (dt.mean()*1e3, dt.std()*1e3, dt.max()*1e3))
fig, ax = plt.subplots(4, 1, figsize=(11, 10), sharex=True)
ax[0].plot(t, w, color='0.7', lw=0.6, label='tacho'); ax[0].plot(t, wh, 'b', lw=0.8, label='estimasi Kalman'); ax[0].plot(t, r, 'k--', label='setpoint')
ax[0].set_ylabel('ω (rad/s)'); ax[0].legend(loc='lower left'); ax[0].set_title(f'Uji gangguan LQG kecepatan, setpoint {sg*R:g} rad/s (gain 17-12): piringan direm/ditahan tangan' + (' [besaran dikali -1]' if sg < 0 else ''))
ax[1].plot(t, V, 'b', lw=0.8); ax[1].set_ylabel('V_m (V)')
ax[2].plot(t, -i, 'r', lw=0.8); ax[2].set_ylabel('arus (A)')
ax[3].plot(t, z, 'm', lw=0.8); ax[3].set_ylabel('integral galat z (rad)'); ax[3].set_xlabel('t (s)')
for n, (a, b) in enumerate(ev, 1):
    for x in ax: x.axvspan(t[a], t[b], color='gold', alpha=0.3)
    ax[0].text(t[a], 1.2*R, f'G{n}', fontweight='bold')
for x in ax: x.grid(True)
fig.tight_layout(); fig.savefig(os.path.join(here, '3. Hasil', tag + '_grafik_gangguan.png'), dpi=130)
fig, ax = plt.subplots(2, len(ev), figsize=(13, 6))
for n, (a, b) in enumerate(ev):
    k = (t >= t[a] - 0.3) & (t <= t[b] + 0.8); tt = t[k] - t[a]
    ax[0, n].plot(tt, w[k], color='0.7', lw=0.6); ax[0, n].plot(tt, wm[k], 'k', lw=0.8); ax[0, n].plot(tt, wh[k], 'b', lw=0.8); ax[0, n].axhline(R, ls='--', c='k')
    ax[0, n].set_title(f'G{n+1}'); ax[1, n].plot(tt, V[k], 'b'); ax[1, n].set_xlabel('t sejak gangguan (s)')
    for x in ax[:, n]: x.grid(True)
ax[0, 0].set_ylabel('ω (rad/s): abu tacho, hitam rata 50 ms, biru estimasi'); ax[1, 0].set_ylabel('V_m (V)')
if sg < 0: fig.suptitle(f'Setpoint {sg*R:g} rad/s: semua besaran dikali -1 (arah setpoint dibuat positif)')
fig.tight_layout(); fig.savefig(os.path.join(here, '3. Hasil', tag + '_gangguan_zoom.png'), dpi=130)
