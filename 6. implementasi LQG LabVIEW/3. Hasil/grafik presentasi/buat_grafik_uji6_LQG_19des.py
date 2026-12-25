#!/usr/bin/env python3
# Claude Science — the python cells of one conversation, exported 2026-12-19 03:39 UTC
# assembled by Claude Science from its record of each cell (the cell's code as read back after it ran) — the code that RAN, nothing re-derived but for ACCOUNT-ID-REMOVED, which stands for an account's folder in a path, and for a cell marked kept, which stands indented inside try/except and ends with the statement that failed; run it top to bottom in one interpreter

# ── cell 1 · run_a4cqywtphpbj4kc8sx073fprmq · succeeded ─────────────────────────────────────────────
import os, numpy as np, matplotlib
matplotlib.use('Agg'); import matplotlib.pyplot as plt
try:  # load Claude Science's figure helpers
    exec(open(os.environ["CS_PLUGINS"] + "/claude-science/skills/sci-core-figure-style/kernel.py", "rb").read())
except (KeyError, OSError):
    print("figure helpers not loaded")
    apply_figure_style = set_frame = panel_letter = goodness_arrow = check_figure = render_check = panel_crops = lambda *a, **k: {}
apply_figure_style(sizes=(13,12,11))
plt.rcParams.update({'axes.grid':True,'grid.color':'#DDE5E8','grid.linewidth':0.7,'axes.edgecolor':'#5A6B75','xtick.color':'#5A6B75','ytick.color':'#5A6B75'})
TEAL='#0F6E7A'; ORG='#E07A2E'; NAVY='#0F2E3D'; GRY='#8A9AA3'; SH='#F6E3D3'; D=180/np.pi
base='/mnt/user-data/uploads/tugas 2/6. implementasi LQG LabVIEW/2. Data mentah/'
files={'L19_step':'uji6_lqg_2026-12-19_run1_30deg_90deg_0deg_tahan8s.txt','L19_g':'uji6_lqg_2026-12-19_run2_gangguan_setpoint30_90_0.txt',
 'A_step':'uji6A_lqg_integrator_2026-12-19_run1_30deg_90deg_0deg_tahan8s.txt','B_step':'uji6B_lqr_tanpa_kalman_2026-12-19_run1_30deg_90deg_0deg.txt'}
runs={}
for k,f in files.items():
    d=np.loadtxt(base+f); runs[k]=dict(zip(['t','r','V','i','w','te','th','wh','tn'],d[:,:9].T))
    R=runs[k]; ch=np.where(np.diff(R['r'])!=0)[0]
    print(k, d.shape, [(round(R['t'][j+1],3), round(R['r'][j+1]*D,1)) for j in ch], round(R['t'][-1],1))

# ── cell 2 · run_q0h8d2k5sd21ehvnssz9g5rs6q · succeeded ─────────────────────────────────────────────
os.makedirs('grafik', exist_ok=True)
stepT={'L19_step':[3.539,20.575,29.771],'A_step':[3.51,24.328,33.559],'B_step':[3.517,10.286,14.499]}
lab=['0° → 30°','30° → 90°','90° → 0°']
GL=[('G1',24.699,25.183),('G2',40.569,40.999),('G3',73.456,73.791),('G4',86.601,87.053),('G5',109.275,109.734),('G6',121.117,121.579)]
def gpanel(ax3,R,m,G,est,label=True,lw=1.0,stag=False):
    t=R['t']
    for k,(n,a,b) in enumerate(G):
        for A in ax3: A.axvspan(a,b,color=SH,lw=0)
        if label: ax3[0].text((a+b)/2,1.01+(0.08 if stag and k%2 else 0),n,transform=ax3[0].get_xaxis_transform(),ha='center',va='bottom',fontsize=10,fontweight='bold',color=ORG)
    A=ax3[0]; A.plot(t[m],R['r'][m]*D,':',color=NAVY,lw=1.4,label='setpoint'); A.plot(t[m],R['te'][m]*D,color=TEAL,lw=1.5,label='encoder')
    if est: A.plot(t[m],R['th'][m]*D,'--',color=ORG,lw=1.1,label='estimasi')
    A.set_ylabel('θ (°)'); lo=min(R['te'][m].min()*D,-5); hi=max(R['te'][m].max()*D,95); A.set_ylim(lo-35,hi+12)
    B=ax3[1]; B.plot(t[m],R['V'][m],color=NAVY,lw=lw); B.set_ylabel('Vm (V)'); B.set_ylim(-11,11); B.set_xlabel('t (s)')

# Shows: grafik/uji6_2026-12-19_step.png: Uji step LQG 19-12 (tahan 8 s), tiga step: θ transien 0,3 s, galat r−θ selama 5 s dalam pita ±1°, dan Vm. Galat diam di 0,6, 3,1 dan 1,8° tanpa menyusut.
# Methods: grafik/uji6_2026-12-19_step.png
# 1. Log uji6 LQG run1 19-12 (tahan 8 s) dibaca, sudut dikonversi ke derajat.
# 2. Baris atas: 0,3 s pertama sesudah tiap step (setpoint, encoder, estimasi Kalman).
# 3. Baris tengah: galat setpoint dikurangi encoder selama 5 s, pita abu = ±1°.
# 4. Baris bawah: Vm selama 5 s (puncak ±10 V di awal step terpotong skala ±3 V).
R=runs['L19_step']; t=R['t']
fig,ax=plt.subplots(3,3,figsize=(7.4,6.6),gridspec_kw={'height_ratios':[1.3,1,0.9]})
for j,t0 in enumerate(stepT['L19_step']):
    m=(t>=t0-0.02)&(t<=t0+0.3); x=t[m]-t0
    A=ax[0,j]; A.plot(x,R['r'][m]*D,':',color=NAVY,lw=1.4,label='setpoint'); A.plot(x,R['te'][m]*D,color=TEAL,lw=1.8,label='encoder'); A.plot(x,R['th'][m]*D,'--',color=ORG,lw=1.3,label='estimasi')
    A.set_title(lab[j],fontweight='bold',color=NAVY,loc='center'); A.set_xlabel('t sejak step (s)')
    m=(t>=t0-0.02)&(t<=t0+5); x=t[m]-t0; e=(R['r'][m]-R['te'][m])*D
    B=ax[1,j]; B.axhspan(-1,1,color='#E6F0F1',lw=0); B.plot(x,e,color=TEAL,lw=1.6); B.axhline(0,color=NAVY,lw=0.8,ls=':'); B.set_ylim(-4,4)
    C=ax[2,j]; C.plot(x,R['V'][m],color=NAVY,lw=1.0); C.set_ylim(-3,3); C.set_xlabel('t sejak step (s)')
    if j==0: A.set_ylabel('θ (°)'); B.set_ylabel('galat r−θ (°)'); C.set_ylabel('Vm (V)')
ax[0,0].legend(loc='lower right',fontsize=10); fig.tight_layout()
fig.savefig('grafik/uji6_2026-12-19_step.png',dpi=200); check_figure(fig,'grafik/uji6_2026-12-19_step.png',final_width_in=6.5,min_pt=9); plt.close(fig)

# Shows: grafik/uji6_2026-12-19_gangguan_keseluruhan.png: Uji gangguan LQG 19-12: θ (setpoint, encoder, estimasi) dan Vm sepanjang 130 s, enam gangguan G1–G6 pada setpoint 30, 90, 0°.
# Methods: grafik/uji6_2026-12-19_gangguan_keseluruhan.png
# 1. Log uji6 LQG run2 gangguan 19-12 dibaca, sudut ke derajat.
# 2. Selang tahan tiap gangguan (t mulai–t rilis) diambil dari file metrik gangguan uji6 19-12 dan diarsir.
# 3. Atas posisi, bawah Vm, seluruh durasi rekaman.
R=runs['L19_g']; m=np.ones_like(R['t'],bool)
fig,ax=plt.subplots(2,1,figsize=(7.4,5.4),sharex=True,gridspec_kw={'height_ratios':[1.5,1]})
gpanel(ax,R,m,GL,True,lw=0.7); ax[0].legend(loc='lower left',fontsize=10,ncol=3); fig.tight_layout()
fig.savefig('grafik/uji6_2026-12-19_gangguan_keseluruhan.png',dpi=200); check_figure(fig,'grafik/uji6_2026-12-19_gangguan_keseluruhan.png',final_width_in=6.75,min_pt=9); plt.close(fig)

# Shows: grafik/uji6_2026-12-19_gangguan_G*.png: Zoom uji gangguan LQG 19-12 per pasangan G (G1–G2 setpoint 30°, G3–G4 90°, G5–G6 0°): θ setpoint, encoder, estimasi dan Vm; selang tahan diarsir.
# Methods: grafik/uji6_2026-12-19_gangguan_G1G2.png, grafik/uji6_2026-12-19_gangguan_G3G4.png, grafik/uji6_2026-12-19_gangguan_G5G6.png
# 1. Log uji6 LQG run2 gangguan 19-12 dibaca, sudut ke derajat.
# 2. Rekaman dipotong per pasangan gangguan yang setpoint-nya sama.
# 3. Selang tahan dari file metrik gangguan diarsir dan diberi label G sesuai nomor di tabel.
for name,ns,a,b in [('G1G2',['G1','G2'],23.5,48),('G3G4',['G3','G4'],72.5,95),('G5G6',['G5','G6'],108.3,130)]:
    m=(R['t']>=a)&(R['t']<=b)
    fig,ax=plt.subplots(2,1,figsize=(7.0,5.4),sharex=True,gridspec_kw={'height_ratios':[1.5,1]})
    gpanel(ax,R,m,[g for g in GL if g[0] in ns],True); ax[0].legend(loc='lower left',fontsize=10,ncol=3); fig.tight_layout()
    fn=f'grafik/uji6_2026-12-19_gangguan_{name}.png'; fig.savefig(fn,dpi=200); check_figure(fig,fn,final_width_in=6.4,min_pt=9); plt.close(fig)

# ── cell 3 · run_yajndgeyh81wk183cnxjm065p9 · succeeded ─────────────────────────────────────────────
sch=[('L19_step','LQG',NAVY,':'),('A_step','A: LQG + integrator',TEAL,'-'),('B_step','B: LQR tanpa Kalman',ORG,'--')]
fig,ax=plt.subplots(2,3,figsize=(7.6,5.6),gridspec_kw={'height_ratios':[1.2,1]})
for j in range(3):
    for key,nm,c,ls in sch:
        R=runs[key]; t=R['t']; t0=stepT[key][j]
        m=(t>=t0)&(t<=t0+3); x=t[m]-t0; ax[0,j].plot(x,(R['r'][m]-R['te'][m])*D,ls,color=c,lw=1.6,label=nm)
        m=(t>=t0-0.01)&(t<=t0+0.4); x=t[m]-t0; ax[1,j].plot(x,R['V'][m],ls,color=c,lw=1.1)
    ax[0,j].axhspan(-1,1,color='#E6F0F1',lw=0,zorder=0); ax[0,j].set_ylim(-5,5); ax[0,j].set_title(lab[j],fontweight='bold',color=NAVY,loc='center'); ax[0,j].set_xlabel('t sejak step (s)')
    ax[1,j].set_ylim(-11,11); ax[1,j].set_xlabel('t sejak step (s)')
ax[0,0].set_ylabel('galat r−θ (°)'); ax[1,0].set_ylabel('Vm (V)')
h,l=ax[0,0].get_legend_handles_labels(); fig.legend(h,l,loc='upper center',ncol=3,fontsize=10,bbox_to_anchor=(0.5,1.0))
fig.tight_layout(rect=(0,0,1,0.94))
# Shows: grafik/banding_tiga_skema_step.png: Perbandingan uji step LQG, A (LQG+integrator), B (LQR tanpa Kalman), semua 19-12: galat r−θ 3 s dan Vm 0,4 s per step. Hanya A yang galatnya terus menyusut ke pita ±1°.
# Changed: kurva LQG kini dari uji ulang 19-12 (tahan 8 s), sebelumnya run 18-12.
# Methods: grafik/banding_tiga_skema_step.png
# 1. Log uji step tiga skema 19-12 (LQG run1 tahan 8 s, A run1 tahan 8 s, B run1) dibaca, sudut ke derajat.
# 2. Waktu tiap step diambil dari perubahan setpoint pada log.
# 3. Atas: galat setpoint dikurangi encoder 0–3 s sesudah step, pita abu = ±1° (skala ±5°, puncak transien terpotong).
# 4. Bawah: Vm 0–0,4 s sesudah step untuk membandingkan kekasaran sinyal kendali.
fig.savefig('grafik/banding_tiga_skema_step.png',dpi=200); check_figure(fig,'grafik/banding_tiga_skema_step.png',final_width_in=6.8,min_pt=9); plt.close(fig)

