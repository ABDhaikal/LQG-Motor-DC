import numpy as np, matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt, sys, os
D=sys.argv[1]
def load(f):
    rows=[]
    for l in open(f):
        try: rows.append([float(x.replace(',','.')) for x in l.split()])
        except: pass
    return np.array([r for r in rows if len(r)>=9])
L=load(os.path.join(D,'uji9_th05_LQR_step_run1.txt')); G=load(os.path.join(D,'uji9_th05_LQG_step_run1.txt'))
def hold(d):
    r=d[:,1]; ch=np.where(np.diff(r)!=0)[0]+1; a,b=ch[0],ch[1]; return slice(b-int(4/0.005),b)
sL,sG=hold(L),hold(G)
print('std wt LQR',np.std(L[sL,4]),'std Vm LQR',np.std(L[sL,2]))
print('std wt LQG',np.std(G[sG,4]),'std what',np.std(G[sG,7]),'std Vm LQG',np.std(G[sG,2]))
fig,ax=plt.subplots(2,1,figsize=(8,6),sharex=True)
t=np.arange(sL.stop-sL.start)*0.005
ax[0].plot(t,G[sG,4],color='#bbbbbb',lw=0.8,label='ω tacho (mentah)'); ax[0].plot(t,G[sG,7],color='#1f77b4',lw=1.3,label='ω̂ Kalman')
ax[0].set_ylabel('ω (rad/s)'); ax[0].legend(fontsize=8); ax[0].grid(alpha=.3); ax[0].set_title('Motor diam di 30° (alat, 4 s terakhir)')
ax[1].plot(t,L[sL,2],color='#d62728',lw=1,label='Vm LQR (pakai tacho langsung)'); ax[1].plot(t,G[sG,2],color='#1f77b4',lw=1.3,label='Vm LQG (pakai ω̂)')
ax[1].set_ylabel('Vm (V)'); ax[1].set_xlabel('waktu (s)'); ax[1].legend(fontsize=8); ax[1].grid(alpha=.3)
plt.tight_layout(); plt.savefig('/tmp/sv/tahap6_alasan_kalman_th05.png',dpi=130)
