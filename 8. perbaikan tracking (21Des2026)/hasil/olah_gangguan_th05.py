import sys,os,numpy as np,csv
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
D,out=sys.argv[1],sys.argv[2]; res=[]
fig,ax=plt.subplots(3,1,figsize=(10,9),sharex=True); cols=['#1f77b4','#ff7f0e','#2ca02c']
for k,s in enumerate(['LQR','LQG','LQGPI']):
  for n in range(1,4):
    f=os.path.join(D,f'uji9_th05_{s}_gangguan_run{n}.txt')
    d=np.array([[float(x.replace(',','.')) for x in l.split()] for l in open(f) if l.strip()])
    t,r,V,th,vg=d[:,0],d[:,1],d[:,2],d[:,5],d[:,8]
    on=np.abs(vg)>0.5; ed=np.flatnonzero(np.diff(on.astype(int)))+1
    t0=t[ed[0]]; ax[k].plot(t-t0,np.degrees(th),color=cols[n-1],lw=1,label=f'run {n}')
    if n==1:
        ax[k].plot(t-t0,np.degrees(r),'k--',lw=.8,label='setpoint')
        ax2=ax[k].twinx(); ax2.plot(t-t0,vg,color='grey',lw=.8,alpha=.6); ax2.set_ylabel('Vg (V)',color='grey'); ax2.set_ylim(-12,12)
    r1=np.degrees(r[ed[0]]); e0=np.degrees(th[ed[0]-1])-r1
    for j,(a,b) in enumerate(zip(ed[::2],ed[1::2])):
        end=ed[2*j+2] if 2*j+2<len(ed) else len(t)-1
        y=np.degrees(th[a:end])-r1; tt=t[a:end]-t[b]; post=y[b-a:]
        out1=np.flatnonzero(np.abs(post)>1); tr=np.nan if abs(post[-100:]).max()>1 else (tt[b-a+out1[-1]+1] if len(out1) else 0)
        res.append([s,n,'%+.0f V'%vg[a],round(t[b]-t[a],2),round(e0,2),round(np.abs(y).max(),1),round(post[-1],2),'' if np.isnan(tr) else round(tr,2),round(np.abs(V[a:end]).max(),2)])
  ax[k].set_title({'LQR':'LQR','LQG':'LQG','LQGPI':'LQG + PI LQ'}[s]+' (θmax 0,5), gangguan tegangan ±3 V di setpoint 90°'); ax[k].set_ylabel('θ (derajat)'); ax[k].grid(alpha=.3); ax[k].legend(fontsize=8,loc='lower left'); ax[k].set_ylim(65,115)
ax[2].set_xlabel('waktu sejak pulsa pertama (s)'); plt.tight_layout(); plt.savefig(os.path.join(out,'tahap6_gangguan_th05_9run.png'),dpi=130)
with open(os.path.join(out,'tahap6_gangguan_th05_ringkas.csv'),'w',newline='') as f:
    w=csv.writer(f,delimiter=';'); w.writerow(['skema','run','pulsa','lama pulsa (s)','galat sebelum pulsa (deg)','simpangan maks (deg)','galat akhir setelah pulsa (deg)','pulih ke pita 1 deg (s setelah lepas)','|Vm| maks (V)']); w.writerows(res)
for x in res: print(x)
