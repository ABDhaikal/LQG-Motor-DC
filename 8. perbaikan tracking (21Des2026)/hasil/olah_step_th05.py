import sys,os,numpy as np,csv
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
D=sys.argv[1]; out=sys.argv[2]
def load(f):
    rows=[]
    for l in open(f):
        try: rows.append([float(x.replace(',','.')) for x in l.split()])
        except: pass
    return np.array([r for r in rows if len(r)>=8])
res=[]; fig,ax=plt.subplots(3,1,figsize=(10,9),sharex=True)
cols={'1':'#1f77b4','2':'#ff7f0e','3':'#2ca02c'}
for k,s in enumerate(['LQR','LQG','LQGPI']):
  for n in '123':
    d=load(os.path.join(D,f'uji9_th05_{s}_step_run{n}.txt')); t,r,V,th=d[:,0],d[:,1],d[:,2],d[:,5]
    ch=np.where(np.diff(r)!=0)[0]+1; t0=t[ch[0]]
    ax[k].plot(t-t0,np.degrees(th),color=cols[n],lw=1,label=f'run {n}')
    if n=='1': ax[k].plot(t-t0,np.degrees(r),'k--',lw=0.8,label='setpoint')
    for a,b in zip(ch,list(ch[1:])+[len(r)]):
        seg=slice(a,b); r1=np.degrees(r[a]); r0=np.degrees(r[a-1]); y=np.degrees(th[seg]); tt=t[seg]-t[a]
        stp=r1-r0; os_=max(0,(y-r1).max()*np.sign(stp) if stp>0 else (r1-y).max())/abs(stp)*100
        e=y[-1]-r1; out1=np.where(abs(y-r1)>1)[0]
        ts=np.nan if abs(y[-200:]-r1).max()>1 else (tt[out1[-1]+1] if len(out1) else 0)
        res.append([s,n,f'{r0:.0f}->{r1:.0f}',round(os_,1),round(e,2),'' if np.isnan(ts) else round(ts,2),round(abs(V[seg]).max(),2),round(V[b-1],2)])
  ax[k].set_title({'LQR':'LQR (θmax 0,5)','LQG':'LQG (θmax 0,5)','LQGPI':'LQG + PI LQ (θmax 0,5)'}[s]); ax[k].set_ylabel('θ (derajat)'); ax[k].grid(alpha=.3); ax[k].legend(fontsize=8,loc='upper right')
ax[2].set_xlabel('waktu sejak step pertama (s)'); plt.tight_layout(); plt.savefig(os.path.join(out,'tahap6_step_th05_9run.png'),dpi=130)
with open(os.path.join(out,'tahap6_step_th05_ringkas.csv'),'w',newline='') as f:
    w=csv.writer(f,delimiter=';'); w.writerow(['skema','run','step (deg)','OS (%)','galat akhir (deg)','ts pita 1 deg (s)','|Vm| maks (V)','Vm akhir (V)']); w.writerows(res)
for x in res: print(x)
