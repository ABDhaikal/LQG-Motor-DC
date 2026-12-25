# Bandingkan LQG tanpa integrator (Uji6, 18-12) vs LQR tanpa Kalman (Uji6B, 19-12): metrik + kehalusan Vm
import numpy as np, csv, os
h = os.path.dirname(os.path.abspath(__file__))
dm = os.path.join(h, '..', '2. Data mentah')
runs = {'LQG (Uji6, 18-12)': 'uji6_lqg_2026-12-18_run1_30deg_90deg_0deg.txt',
        'LQR tanpa Kalman (Uji6B, 19-12)': 'uji6B_lqr_tanpa_kalman_2026-12-19_run1_30deg_90deg_0deg.txt'}
met = {'LQG (Uji6, 18-12)': 'uji6_2026-12-18_run1_metrik.csv', 'LQR tanpa Kalman (Uji6B, 19-12)': 'uji6B_2026-12-19_run1_metrik.csv'}
rows = []
for nama, f in runs.items():
    d = np.loadtxt(os.path.join(dm, f)); t, r, V = d[:,0], d[:,1], d[:,2]
    ist = list(np.where(np.diff(r) != 0)[0] + 1) + [len(r)]
    m = list(csv.DictReader(open(os.path.join(h, met[nama]))))
    for j in range(len(ist)-1):
        a, b = ist[j], ist[j+1]; tt = t[a:b] - t[a]; v = V[a:b]
        tr = v[(tt > 0.05) & (tt < 0.4)]; tn = v[tt > 1.0]
        rows.append([nama, m[j]['dari_deg'][:5], m[j]['ke_deg'][:5], f"{float(m[j]['OS_persen']):.1f}",
                     m[j]['ts_2persen_s'][:5], f"{float(m[j]['galat_tunak_deg']):.2f}",
                     f"{tr.std():.2f}", f"{np.abs(np.diff(tr)).mean():.2f}", f"{tn.std():.3f}"])
hdr = ['skema','dari_deg','ke_deg','OS_persen','ts_2persen_s','galat_tunak_deg','std_Vm_0p05_0p4s_V','rerata_lompatan_Vm_V','std_Vm_tunak_V']
with open(os.path.join(h, 'banding_uji6_LQG_vs_uji6B_LQR_2026-12-19.csv'), 'w', newline='') as fo:
    w = csv.writer(fo); w.writerow(hdr); w.writerows(rows)
for r_ in [hdr] + rows: print(' | '.join(r_))
