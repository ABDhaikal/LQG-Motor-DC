#!/usr/bin/env python3
# Claude Science — the python cells of one conversation, exported 2026-12-19 03:31 UTC
# assembled by Claude Science from its record of each cell (the cell's code as read back after it ran) — the code that RAN, nothing re-derived but for ACCOUNT-ID-REMOVED, which stands for an account's folder in a path, and for a cell marked kept, which stands indented inside try/except and ends with the statement that failed; run it top to bottom in one interpreter

# ── cell 1 · run_yej5jc4axy5gkb4kg0fh4bpmq2 · failed — kept as far as the statement that failed in the chat, since later cells may use what it set before that; a re-run prints its error and goes on ──
try:
    import numpy as np, pandas as pd, os
    B='/mnt/user-data/uploads/tugas 2/6. implementasi LQG LabVIEW/'
    D=180/np.pi
    def load(f):
        d=np.loadtxt(B+'2. Data mentah/'+f); return {k:d[:,i] for i,k in enumerate(['t','r','V','i','w','te','th','wh','tn'])}
    runs={'A_step':load('uji6A_lqg_integrator_2026-12-19_run1_30deg_90deg_0deg_tahan8s.txt'),
          'B_step':load('uji6B_lqr_tanpa_kalman_2026-12-19_run1_30deg_90deg_0deg.txt'),
          'A_g':load('uji6A_lqg_integrator_2026-12-19_run2_gangguan_setpoint30_90_0.txt'),
          'B_g':load('uji6B_lqr_tanpa_kalman_2026-12-19_run2_gangguan_setpoint30_90_0.txt')}
    lq='/mnt/user-data/uploads/tugas 2/6. implementasi LQG LabVIEW/2. Data mentah/uji6_lqg_2026-12-18_run1_30deg_90deg_0deg.txt'
    if os.path.exists(lq): runs['L_step']=load('uji6_lqg_2026-12-18_run1_30deg_90deg_0deg.txt')
    for k,v in runs.items():
        ch=np.where(np.abs(np.diff(v['r']))>1e-6)[0]+1
        print(k, len(v['t']), 'tend %.1f'%v['t'][-1], 'setpoint changes at', [(round(v['t'][j],3), round(v['r'][j]*D,1)) for j in ch])
    gA=pd.read_csv(B+'3. Hasil/uji6A_2026-12-19_run2_gangguan_metrik.csv'); gB=pd.read_csv(B+'3. Hasil/uji6B_2026-12-19_run2_gangguan_metrik.csv')
except Exception:
    __import__("builtins").print("cell 1 failed; going on:", __import__("builtins").ascii(__import__("sys").exc_info()[1]))

# ── cell 2 · run_3bt270cjcjybbsbv9rssvgrk15 · succeeded ─────────────────────────────────────────────
print('runs' in globals(), list(runs.keys()) if 'runs' in globals() else None)
import os; print(os.getcwd())

# ── cell 3 · run_qpcy6zbsea30s25bzx7gwytbne · succeeded ─────────────────────────────────────────────
import os, numpy as np, matplotlib
matplotlib.use('Agg'); import matplotlib.pyplot as plt
try:  # load Claude Science's figure helpers
    exec(open(os.environ["CS_PLUGINS"] + "/claude-science/skills/sci-core-figure-style/kernel.py", "rb").read())
except (KeyError, OSError):
    print("figure helpers not loaded")
    apply_figure_style = set_frame = panel_letter = goodness_arrow = check_figure = render_check = panel_crops = lambda *a, **k: {}
apply_figure_style(sizes=(13,12,11))
plt.rcParams.update({'axes.grid':True,'grid.color':'#DDE5E8','grid.linewidth':0.7,'axes.edgecolor':'#5A6B75','xtick.color':'#5A6B75','ytick.color':'#5A6B75'})
TEAL='#0F6E7A'; ORG='#E07A2E'; NAVY='#0F2E3D'; GRY='#8A9AA3'; SH='#F6E3D3'
D=180/np.pi
os.makedirs('grafik', exist_ok=True)
stepT={'A_step':[3.51,24.328,33.559],'B_step':[3.517,10.286,14.499],'L_step':[6.044,13.409,17.605]}
lab=['0° → 30°','30° → 90°','90° → 0°']
def stepfig(key, win, fn, est=True):
    R=runs[key]; t=R['t']
    fig,ax=plt.subplots(2,3,figsize=(7.4,5.6),sharex=True,gridspec_kw={'height_ratios':[1.5,1]})
    for j,t0 in enumerate(stepT[key]):
        m=(t>=t0-0.02)&(t<=t0+win); x=t[m]-t0
        A=ax[0,j]; A.plot(x,R['r'][m]*D,':',color=NAVY,lw=1.4,label='setpoint'); A.plot(x,R['te'][m]*D,color=TEAL,lw=1.8,label='encoder')
        if est: A.plot(x,R['th'][m]*D,'--',color=ORG,lw=1.3,label='estimasi')
        A.set_title(lab[j],fontweight='bold',color=NAVY,loc='center')
        B=ax[1,j]; B.plot(x,R['V'][m],color=NAVY,lw=1.0); B.set_ylim(-11,11); B.set_xlabel('t sejak step (s)')
        if j==0: A.set_ylabel('θ (°)'); B.set_ylabel('Vm (V)')
    ax[0,0].legend(loc='lower right',fontsize=10)
    fig.tight_layout(); fig.savefig(fn,dpi=200); return fig
# Shows: grafik/uji6A_step.png: Uji step skema A (LQG + integrator): θ setpoint, encoder, estimasi Kalman dan Vm terhadap waktu sejak step, tiga step 0→30, 30→90, 90→0°.
# Methods: grafik/uji6A_step.png
# 1. Log uji6A run1 (tahan 8 s) dibaca, sudut dikonversi ke derajat.
# 2. Tiap step dipotong dari 0,02 s sebelum step sampai 5 s sesudahnya.
# 3. Baris atas posisi (setpoint, encoder, estimasi Kalman), baris bawah tegangan motor Vm.
f=stepfig('A_step',5.0,'grafik/uji6A_step.png'); check_figure(f,'grafik/uji6A_step.png',final_width_in=6.5,min_pt=9); plt.close(f)
# Shows: grafik/uji6B_step.png: Uji step skema B (LQR tanpa Kalman): θ setpoint dan encoder serta Vm terhadap waktu sejak step, tiga step.
# Methods: grafik/uji6B_step.png
# 1. Log uji6B run1 dibaca, sudut dikonversi ke derajat.
# 2. Tiap step dipotong dari 0,02 s sebelum sampai 0,6 s sesudahnya.
# 3. Baris atas posisi (setpoint, encoder), baris bawah Vm; skema B tidak memakai estimasi.
f=stepfig('B_step',0.6,'grafik/uji6B_step.png',est=False); check_figure(f,'grafik/uji6B_step.png',final_width_in=6.5,min_pt=9); plt.close(f)

# ── cell 4 · run_w53s9t38q51e1efj4wn6z420dx · succeeded ─────────────────────────────────────────────
R=runs['A_step']; t=R['t']
fig,ax=plt.subplots(3,3,figsize=(7.4,6.6),gridspec_kw={'height_ratios':[1.3,1,0.9]})
for j,t0 in enumerate(stepT['A_step']):
    m=(t>=t0-0.02)&(t<=t0+0.3); x=t[m]-t0
    A=ax[0,j]; A.plot(x,R['r'][m]*D,':',color=NAVY,lw=1.4,label='setpoint'); A.plot(x,R['te'][m]*D,color=TEAL,lw=1.8,label='encoder'); A.plot(x,R['th'][m]*D,'--',color=ORG,lw=1.3,label='estimasi')
    A.set_title(lab[j],fontweight='bold',color=NAVY,loc='center'); A.set_xlabel('t sejak step (s)')
    m=(t>=t0-0.02)&(t<=t0+5); x=t[m]-t0; e=(R['te'][m]-R['r'][m])*D
    B=ax[1,j]; B.axhspan(-1,1,color='#E6F0F1',lw=0); B.plot(x,e,color=TEAL,lw=1.6); B.axhline(0,color=NAVY,lw=0.8,ls=':'); B.set_ylim(-4,4)
    C=ax[2,j]; C.plot(x,R['V'][m],color=NAVY,lw=1.0); C.set_ylim(-3,3); C.set_xlabel('t sejak step (s)')
    if j==0: A.set_ylabel('θ (°)'); B.set_ylabel('galat θ−r (°)'); C.set_ylabel('Vm (V)')
ax[0,0].legend(loc='lower right',fontsize=10)
fig.tight_layout()
# Shows: grafik/uji6A_step.png: Uji step skema A (LQG + integrator), tiga step: θ transien 0,3 s, galat θ−r selama 5 s dalam pita ±1°, dan Vm. Galat turun pelan bertahap ke ≈0 dalam sekitar 2 s.
# Changed: baris atas kini hanya 0,3 s pertama; ditambah baris galat θ−r (±4°) dan Vm diperbesar (±3 V) agar efek integrator terlihat.
# Methods: grafik/uji6A_step.png
# 1. Log uji6A run1 (tahan 8 s) dibaca, sudut dikonversi ke derajat.
# 2. Baris atas: 0,3 s pertama sesudah tiap step (setpoint, encoder, estimasi Kalman).
# 3. Baris tengah: galat encoder terhadap setpoint selama 5 s, pita abu = ±1°.
# 4. Baris bawah: tegangan motor Vm selama 5 s (puncak ±10 V di awal step terpotong skala ±3 V).
fig.savefig('grafik/uji6A_step.png',dpi=200); check_figure(fig,'grafik/uji6A_step.png',final_width_in=6.5,min_pt=9); plt.close(fig)

# ── cell 5 · run_f38fgdz0hzd0ncvrtp28mjkdh8 · succeeded ─────────────────────────────────────────────
GA=[('G1',5.217,6.032),('G2',15.755,16.97),('G3',37.668,38.697),('G4',49.769,50.569),('G5',83.102,83.905),('G6',97.998,98.806),('G7',127.518,128.211),('G8',138.541,139.376)]
GB=[('G1',7.554,8.285),('G2',9.539,10.28),('G3',11.425,12.154),('G4',12.958,13.984),('G5',19.599,20.178),('G6',21.213,21.908),('G7',22.685,23.421),('G8',24.176,25.183),('G9',30.178,30.712),('G10',31.808,32.472),('G11',33.287,34.008),('G12',34.91,35.697)]
def gpanel(ax3,R,m,G,est,label=True,lw=1.0):
    t=R['t']
    for n,a,b in G:
        for A in ax3: A.axvspan(a,b,color=SH,lw=0)
        if label: ax3[0].text((a+b)/2,123,n,ha='center',va='bottom',fontsize=10,fontweight='bold',color=ORG)
    A=ax3[0]; A.plot(t[m],R['r'][m]*D,':',color=NAVY,lw=1.4,label='setpoint'); A.plot(t[m],R['te'][m]*D,color=TEAL,lw=1.5,label='encoder')
    if est: A.plot(t[m],R['th'][m]*D,'--',color=ORG,lw=1.1,label='estimasi')
    A.set_ylabel('θ (°)'); A.set_ylim(-95,140)
    B=ax3[1]; B.plot(t[m],R['V'][m],color=NAVY,lw=lw); B.set_ylabel('Vm (V)'); B.set_ylim(-11,11)
    ax3[1].set_xlabel('t (s)')
def allfig(key,G,est,fn):
    R=runs[key]; m=np.ones_like(R['t'],bool)
    fig,ax=plt.subplots(2,1,figsize=(7.4,5.4),sharex=True,gridspec_kw={'height_ratios':[1.5,1]})
    gpanel(ax,R,m,G,est,lw=0.7); ax[0].legend(loc='lower left',fontsize=10,ncol=3)
    fig.tight_layout(); fig.savefig(fn,dpi=200); check_figure(fig,fn,final_width_in=6.75,min_pt=9); plt.close(fig)
# Shows: grafik/uji6A_gangguan_keseluruhan.png: Uji gangguan skema A: θ (setpoint, encoder, estimasi) dan Vm sepanjang 150 s, delapan gangguan G1–G8 ditandai pada setpoint 0, 30, 90, 0°.
# Methods: grafik/uji6A_gangguan_keseluruhan.png
# 1. Log uji6A run2 gangguan dibaca, sudut ke derajat.
# 2. Selang tahan tiap gangguan (t mulai–t rilis) diambil dari file metrik gangguan uji6A dan diarsir.
# 3. Atas posisi, bawah Vm, seluruh durasi rekaman.
allfig('A_g',GA,True,'grafik/uji6A_gangguan_keseluruhan.png')
# Shows: grafik/uji6B_gangguan_keseluruhan.png: Uji gangguan skema B: θ (setpoint, encoder) dan Vm sepanjang 38 s, dua belas gangguan G1–G12 pada setpoint 30, 90, 0°.
# Methods: grafik/uji6B_gangguan_keseluruhan.png
# 1. Log uji6B run2 gangguan dibaca, sudut ke derajat.
# 2. Selang tahan tiap gangguan diambil dari file metrik gangguan uji6B dan diarsir.
# 3. Atas posisi, bawah Vm, seluruh durasi rekaman.
allfig('B_g',GB,False,'grafik/uji6B_gangguan_keseluruhan.png')

# ── cell 6 · run_awkbke0a7kf1p4q99x3hd5qcey · succeeded ─────────────────────────────────────────────
def gpanel(ax3,R,m,G,est,label=True,lw=1.0,stag=False):
    t=R['t']
    for k,(n,a,b) in enumerate(G):
        for A in ax3: A.axvspan(a,b,color=SH,lw=0)
        if label: ax3[0].text((a+b)/2,1.01+(0.08 if stag and k%2 else 0),n,transform=ax3[0].get_xaxis_transform(),ha='center',va='bottom',fontsize=10,fontweight='bold',color=ORG)
    A=ax3[0]; A.plot(t[m],R['r'][m]*D,':',color=NAVY,lw=1.4,label='setpoint'); A.plot(t[m],R['te'][m]*D,color=TEAL,lw=1.5,label='encoder')
    if est: A.plot(t[m],R['th'][m]*D,'--',color=ORG,lw=1.1,label='estimasi')
    A.set_ylabel('θ (°)'); lo=min(R['te'][m].min()*D,-5); hi=max(R['te'][m].max()*D,95); A.set_ylim(lo-35,hi+12)
    B=ax3[1]; B.plot(t[m],R['V'][m],color=NAVY,lw=lw); B.set_ylabel('Vm (V)'); B.set_ylim(-11,11)
    ax3[1].set_xlabel('t (s)')
def allfig(key,G,est,fn,stag=False):
    R=runs[key]; m=np.ones_like(R['t'],bool)
    fig,ax=plt.subplots(2,1,figsize=(7.4,5.4),sharex=True,gridspec_kw={'height_ratios':[1.5,1]})
    gpanel(ax,R,m,G,est,lw=0.7,stag=stag); ax[0].legend(loc='lower left',fontsize=10,ncol=3)
    fig.tight_layout(); fig.savefig(fn,dpi=200); check_figure(fig,fn,final_width_in=6.75,min_pt=9); plt.close(fig)
# Shows: grafik/uji6A_gangguan_keseluruhan.png: Uji gangguan skema A: θ (setpoint, encoder, estimasi) dan Vm sepanjang 150 s, delapan gangguan G1–G8 ditandai pada setpoint 0, 30, 90, 0°.
# Changed: batas sumbu θ diperlebar agar simpangan G5 tidak terpotong; label G dipindah ke atas panel.
# Methods: grafik/uji6A_gangguan_keseluruhan.png
# 1. Log uji6A run2 gangguan dibaca, sudut ke derajat.
# 2. Selang tahan tiap gangguan (t mulai–t rilis) diambil dari file metrik gangguan uji6A dan diarsir.
# 3. Atas posisi, bawah Vm, seluruh durasi rekaman.
allfig('A_g',GA,True,'grafik/uji6A_gangguan_keseluruhan.png')
# Shows: grafik/uji6B_gangguan_keseluruhan.png: Uji gangguan skema B: θ (setpoint, encoder) dan Vm sepanjang 38 s, dua belas gangguan G1–G12 pada setpoint 30, 90, 0°.
# Changed: batas sumbu θ diperlebar agar simpangan G5–G6 tidak terpotong; label G dipindah ke atas panel dan diselang-seling.
# Methods: grafik/uji6B_gangguan_keseluruhan.png
# 1. Log uji6B run2 gangguan dibaca, sudut ke derajat.
# 2. Selang tahan tiap gangguan diambil dari file metrik gangguan uji6B dan diarsir.
# 3. Atas posisi, bawah Vm, seluruh durasi rekaman.
allfig('B_g',GB,False,'grafik/uji6B_gangguan_keseluruhan.png',stag=True)

# ── cell 7 · run_a7vpvk3ftv5mv9hzp4qmdt20b4 · succeeded ─────────────────────────────────────────────
grpA=[('A_G1G2',['G1','G2'],4.5,21,'setpoint 0°'),('A_G3G4',['G3','G4'],37,56,'setpoint 30°'),('A_G5G6',['G5','G6'],82.5,104,'setpoint 90°'),('A_G7G8',['G7','G8'],126.8,145,'setpoint 0° (kembali dari 90°)')]
grpB=[('B_G1-G4',['G1','G2','G3','G4'],6.9,17.0,'setpoint 30°'),('B_G5-G8',['G5','G6','G7','G8'],19.0,27.0,'setpoint 90°'),('B_G9-G12',['G9','G10','G11','G12'],29.6,37.5,'setpoint 0°')]
def grpfig(key,G,grp,est):
    R=runs[key]; out=[]
    for name,ns,a,b,sp in grp:
        m=(R['t']>=a)&(R['t']<=b); GG=[g for g in G if g[0] in ns]
        fig,ax=plt.subplots(2,1,figsize=(7.0,5.4),sharex=True,gridspec_kw={'height_ratios':[1.5,1]})
        gpanel(ax,R,m,GG,est,lw=1.0)
        ax[0].legend(loc='lower left',fontsize=10,ncol=3)
        fn=f'grafik/uji6{name[0]}_gangguan_{name[2:]}.png'
        fig.tight_layout(); fig.savefig(fn,dpi=200); r=check_figure(fig,fn,final_width_in=6.4,min_pt=9); plt.close(fig); out.append(fn)
    return out
# Shows: grafik/uji6A_gangguan_G*.png: Zoom uji gangguan skema A per pasangan G (G1–G2 setpoint 0°, G3–G4 30°, G5–G6 90°, G7–G8 0°): θ setpoint, encoder, estimasi dan Vm; selang tahan diarsir.
# Methods: grafik/uji6A_gangguan_G1G2.png, grafik/uji6A_gangguan_G3G4.png, grafik/uji6A_gangguan_G5G6.png, grafik/uji6A_gangguan_G7G8.png
# 1. Log uji6A run2 gangguan dibaca, sudut ke derajat.
# 2. Rekaman dipotong per pasangan gangguan yang setpoint-nya sama.
# 3. Selang tahan (t mulai–t rilis) dari file metrik gangguan uji6A diarsir dan diberi label G sesuai nomor di tabel.
print(grpfig('A_g',GA,grpA,True))
# Shows: grafik/uji6B_gangguan_G*.png: Zoom uji gangguan skema B per kelompok empat G (G1–G4 setpoint 30°, G5–G8 90°, G9–G12 0°): θ setpoint, encoder dan Vm; selang tahan diarsir.
# Methods: grafik/uji6B_gangguan_G1-G4.png, grafik/uji6B_gangguan_G5-G8.png, grafik/uji6B_gangguan_G9-G12.png
# 1. Log uji6B run2 gangguan dibaca, sudut ke derajat.
# 2. Rekaman dipotong per kelompok gangguan yang setpoint-nya sama.
# 3. Selang tahan dari file metrik gangguan uji6B diarsir dan diberi label G sesuai nomor di tabel.
print(grpfig('B_g',GB,grpB,False))

# ── cell 8 · run_vd2xryg795thyxqjrbs5eaftr3 · succeeded ─────────────────────────────────────────────
sch=[('L_step','LQG',NAVY,':'),('A_step','A: LQG + integrator',TEAL,'-'),('B_step','B: LQR tanpa Kalman',ORG,'--')]
fig,ax=plt.subplots(2,3,figsize=(7.6,5.6),gridspec_kw={'height_ratios':[1.2,1]})
for j in range(3):
    for key,nm,c,ls in sch:
        R=runs[key]; t=R['t']; t0=stepT[key][j]
        m=(t>=t0)&(t<=t0+3); x=t[m]-t0; ax[0,j].plot(x,(R['te'][m]-R['r'][m])*D,ls,color=c,lw=1.6,label=nm)
        m=(t>=t0-0.01)&(t<=t0+0.4); x=t[m]-t0; ax[1,j].plot(x,R['V'][m],ls,color=c,lw=1.1)
    ax[0,j].axhspan(-1,1,color='#E6F0F1',lw=0,zorder=0); ax[0,j].set_ylim(-5,5); ax[0,j].set_title(lab[j],fontweight='bold',color=NAVY,loc='center'); ax[0,j].set_xlabel('t sejak step (s)')
    ax[1,j].set_ylim(-11,11); ax[1,j].set_xlabel('t sejak step (s)')
ax[0,0].set_ylabel('galat θ−r (°)'); ax[1,0].set_ylabel('Vm (V)')
h,l=ax[0,0].get_legend_handles_labels(); fig.legend(h,l,loc='upper center',ncol=3,fontsize=10,bbox_to_anchor=(0.5,1.0))
fig.tight_layout(rect=(0,0,1,0.94))
# Shows: grafik/banding_tiga_skema_step.png: Perbandingan uji step LQG, A (LQG+integrator), B (LQR tanpa Kalman): galat θ−r 3 s dan Vm 0,4 s per step. Hanya A yang galatnya terus menyusut ke pita ±1°.
# Methods: grafik/banding_tiga_skema_step.png
# 1. Log uji step tiga skema (LQG 18-12 run1, A 19-12 run1, B 19-12 run1) dibaca, sudut ke derajat.
# 2. Waktu tiap step diambil dari perubahan setpoint pada log.
# 3. Atas: galat encoder terhadap setpoint 0–3 s sesudah step, pita abu = ±1° (skala ±5°, puncak transien terpotong).
# 4. Bawah: Vm 0–0,4 s sesudah step untuk membandingkan kekasaran sinyal kendali.
fig.savefig('grafik/banding_tiga_skema_step.png',dpi=200); check_figure(fig,'grafik/banding_tiga_skema_step.png',final_width_in=6.8,min_pt=9); plt.close(fig)

# ── cell 9 · run_3zy8qcbqytbtg2wp4gm7nqz9ws · succeeded ─────────────────────────────────────────────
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
# Shows: grafik/banding_tiga_skema_step.png: Perbandingan uji step LQG, A (LQG+integrator), B (LQR tanpa Kalman): galat r−θ 3 s dan Vm 0,4 s per step. Hanya A yang galatnya terus menyusut ke pita ±1°.
# Changed: galat kini r−θ (tanda sama dengan file metrik), sebelumnya θ−r.
# Methods: grafik/banding_tiga_skema_step.png
# 1. Log uji step tiga skema (LQG 18-12 run1, A 19-12 run1, B 19-12 run1) dibaca, sudut ke derajat.
# 2. Waktu tiap step diambil dari perubahan setpoint pada log.
# 3. Atas: galat setpoint dikurangi encoder 0–3 s sesudah step, pita abu = ±1° (skala ±5°, puncak transien terpotong).
# 4. Bawah: Vm 0–0,4 s sesudah step untuk membandingkan kekasaran sinyal kendali.
fig.savefig('grafik/banding_tiga_skema_step.png',dpi=200); check_figure(fig,'grafik/banding_tiga_skema_step.png',final_width_in=6.8,min_pt=9); plt.close(fig)

R=runs['A_step']; t=R['t']
fig,ax=plt.subplots(3,3,figsize=(7.4,6.6),gridspec_kw={'height_ratios':[1.3,1,0.9]})
for j,t0 in enumerate(stepT['A_step']):
    m=(t>=t0-0.02)&(t<=t0+0.3); x=t[m]-t0
    A=ax[0,j]; A.plot(x,R['r'][m]*D,':',color=NAVY,lw=1.4,label='setpoint'); A.plot(x,R['te'][m]*D,color=TEAL,lw=1.8,label='encoder'); A.plot(x,R['th'][m]*D,'--',color=ORG,lw=1.3,label='estimasi')
    A.set_title(lab[j],fontweight='bold',color=NAVY,loc='center'); A.set_xlabel('t sejak step (s)')
    m=(t>=t0-0.02)&(t<=t0+5); x=t[m]-t0; e=(R['r'][m]-R['te'][m])*D
    B=ax[1,j]; B.axhspan(-1,1,color='#E6F0F1',lw=0); B.plot(x,e,color=TEAL,lw=1.6); B.axhline(0,color=NAVY,lw=0.8,ls=':'); B.set_ylim(-4,4)
    C=ax[2,j]; C.plot(x,R['V'][m],color=NAVY,lw=1.0); C.set_ylim(-3,3); C.set_xlabel('t sejak step (s)')
    if j==0: A.set_ylabel('θ (°)'); B.set_ylabel('galat r−θ (°)'); C.set_ylabel('Vm (V)')
ax[0,0].legend(loc='lower right',fontsize=10)
fig.tight_layout()
# Shows: grafik/uji6A_step.png: Uji step skema A (LQG + integrator), tiga step: θ transien 0,3 s, galat r−θ selama 5 s dalam pita ±1°, dan Vm. Galat turun bertahap ke pita ±1° dalam sekitar 2 s.
# Changed: galat kini r−θ (tanda sama dengan file metrik), sebelumnya θ−r.
# Methods: grafik/uji6A_step.png
# 1. Log uji6A run1 (tahan 8 s) dibaca, sudut dikonversi ke derajat.
# 2. Baris atas: 0,3 s pertama sesudah tiap step (setpoint, encoder, estimasi Kalman).
# 3. Baris tengah: galat setpoint dikurangi encoder selama 5 s, pita abu = ±1°.
# 4. Baris bawah: tegangan motor Vm selama 5 s (puncak ±10 V di awal step terpotong skala ±3 V).
fig.savefig('grafik/uji6A_step.png',dpi=200); check_figure(fig,'grafik/uji6A_step.png',final_width_in=6.5,min_pt=9); plt.close(fig)

# ── cell 10 · run_pec3tygbd54wxa5tt0t04b22af · succeeded ────────────────────────────────────────────
for key in ['L_step','A_step','B_step']:
    R=runs[key]; t=R['t']; out=[]
    for t0 in stepT[key]:
        m=(t>=t0)&(t<=t0+0.5); v=R['V'][m]
        out.append((round(np.std(v),2), round(np.mean(np.abs(np.diff(v))),2)))
    print(key,out)

