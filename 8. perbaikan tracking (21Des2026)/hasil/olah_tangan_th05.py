import sys,os,numpy as np
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
D,out=sys.argv[1],sys.argv[2]
fig,ax=plt.subplots(3,1,figsize=(10,9),sharex=False)
for k,s in enumerate(['LQR','LQG','LQGPI']):
    d=np.array([[float(x.replace(',','.')) for x in l.split()] for l in open(os.path.join(D,f'uji9_th05_{s}_tangan_run1.txt')) if l.strip()])
    t,r,V,i,w,th,vg=d[:,0],d[:,1],d[:,2],d[:,3],d[:,4],d[:,5],d[:,8]
    print('==',s,'N',len(t),'T',t[-1],'r vals',np.unique(np.round(np.degrees(r))),'Vg max',abs(vg).max())
    ch=np.flatnonzero(np.diff(r))+1
    print(' setpoint changes t=',np.round(t[ch],2))
    e=np.degrees(th-r)
    # coarse timeline every 0.5 s after first change
    for T in np.arange(0,t[-1],0.5):
        j=np.searchsorted(t,T); 
        if j<len(t): print('  t=%5.1f r=%4.0f th=%7.2f e=%6.2f V=%6.2f i=%.3f'%(t[j],np.degrees(r[j]),np.degrees(th[j]),e[j],V[j],i[j]))
    a=ax[k]; a.plot(t,np.degrees(th),label='θ'); a.plot(t,np.degrees(r),'k--',lw=.8,label='setpoint'); a.set_ylabel('θ (derajat)')
    a2=a.twinx(); a2.plot(t,V,color='tab:red',lw=.7,alpha=.6); a2.set_ylabel('Vm (V)',color='tab:red'); a2.set_ylim(-11,11)
    a.set_title({'LQR':'LQR','LQG':'LQG','LQGPI':'LQG + PI LQ'}[s]+' (θmax 0,5), gangguan tangan'); a.grid(alpha=.3); a.legend(fontsize=8,loc='lower right')
ax[2].set_xlabel('waktu (s)'); plt.tight_layout(); plt.savefig(os.path.join(out,'tahap6_tangan_th05_3run.png'),dpi=130)
