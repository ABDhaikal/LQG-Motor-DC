import sys,os,numpy as np,csv
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
D=sys.argv[1]; out=sys.argv[2]
a,b=8.7021,286.2139; Vc=0.473; Vmax=10; q=2*np.pi/1440/1.1277
def load(f):
    rows=[]
    for l in open(f):
        try: rows.append([float(x.replace(',','.')) for x in l.split()])
        except: pass
    return np.array([r for r in rows if len(r)>=9])
def sim(s,r,Vg,Vstat,rng,sig_w):
    N=len(r); th=w=0.0; x=[0,0,0]; z=0.0; thm=np.zeros(N); Vo=np.zeros(N)
    for k in range(N):
        thq=np.round(th/q)*q; wt=w+rng.normal(0,sig_w)
        if s=='LQR':
            Vs=15.4966*r[k]-(15.4966*thq+0.3117*wt)
        else:
            thp=x[0]+0.004893*x[1]+0.003526*x[2]; wp=0.957423*x[1]+1.400383*x[2]
            e1=thq-thp; e2=wt-wp; x[0]=thp+0.651084*e1+0.000155*e2; x[1]=wp+68.735087*e1+0.048894*e2
            if s=='LQG': Vs=15.4966*r[k]-(15.4966*x[0]+0.3117*x[1])
            else:
                ez=thq-r[k]; Vs=16.3464*r[k]-(16.3464*x[0]+0.3184*x[1])-38.503*z
                if abs(x[1])<=5 and (abs(Vs)<=Vmax or (Vs>Vmax and ez>0) or (Vs<-Vmax and ez<0)): z+=ez*0.005
                z=np.clip(z,-Vmax/38.503,Vmax/38.503)
        Vs=np.clip(Vs,-Vmax,Vmax)
        if s!='LQR':
            ue=Vs-(0.473 if x[1]>5 else -0.473 if x[1]<-5 else 0); x[2]=ue
        Vt=np.clip(Vs+Vg[k],-Vmax,Vmax); thm[k]=thq; Vo[k]=Vs
        for _ in range(10):   # 0,5 ms substep, gesekan Coulomb + statis
            h=0.0005
            if w==0.0 and abs(Vt)<=Vstat: continue
            sg=np.sign(w) if w!=0 else np.sign(Vt)
            wn=w+h*(-a*w+b*(Vt-Vc*sg))
            if w!=0 and np.sign(wn)!=np.sign(w) and abs(Vt)<=Vstat: wn=0.0
            th+=h*0.5*(w+wn); w=wn
    return thm,Vo
rows=[]; figs={}
for jenis in ['step','gangguan']:
  fig,ax=plt.subplots(3,1,figsize=(10,9),sharex=True)
  for k,s in enumerate(['LQR','LQG','LQGPI']):
    d=load(os.path.join(D,f'uji9_th05_{s}_{jenis}_run1.txt')); t,r,V,wt,th,Vg=d[:,0],d[:,1],d[:,2],d[:,4],d[:,5],d[:,8]
    sig=np.std(wt[220:400])
    i0=200; rr=r[i0:]; gg=Vg[i0:]; tt=t[i0:]
    ch=np.where(np.diff(rr)!=0)[0]+1; tref=tt[ch[0]] if jenis=='step' else tt[np.where(abs(gg)>0.1)[0][0]]
    ax[k].plot(tt-tref,np.degrees(th[i0:]),color='#1f77b4',lw=1.2,label='alat (run 1)')
    for Vst,c,ls in [(0.473,'#d62728','--'),(2.0,'#2ca02c','-.')]:
      ths,Vs_=sim(s,rr,gg,Vst,np.random.default_rng(1),sig)
      ax[k].plot(tt-tref,np.degrees(ths),color=c,ls=ls,lw=1.1,label=f'simulasi, gesekan statis {Vst:.2f} V'.replace('.',','))
      # metrik: galat akhir di tiap plateau (sampel terakhir sebelum perubahan r atau sebelum pulsa/akhir)
      ends=[]
      if jenis=='step':
        for a_,b_ in zip(ch,list(ch[1:])+[len(rr)]): ends.append((np.degrees(rr[a_]),b_-1))
      else:
        on=np.where(np.diff((abs(gg)>0.1).astype(int))==-1)[0]
        nxt=list(np.where(np.diff((abs(gg)>0.1).astype(int))==1)[0][1:])+[len(rr)-1]
        for a_,b_ in zip(on,nxt): ends.append((np.degrees(rr[b_]),b_-1))
      for ref,e in ends:
        rows.append([s,jenis,f'{Vst:.2f}',f'{ref:.0f}',round(np.degrees(th[i0+e])-ref,2),round(np.degrees(ths[e])-ref,2)])
    ax[k].plot(tt-tref,np.degrees(rr),'k:',lw=0.8,label='setpoint')
    ax[k].set_title({'LQR':'LQR','LQG':'LQG','LQGPI':'LQG + PI LQ'}[s]+(': uji step' if jenis=='step' else ': gangguan tegangan ±3 V')); ax[k].set_ylabel('θ (derajat)'); ax[k].grid(alpha=.3); ax[k].legend(fontsize=7,loc='best')
    if jenis=='gangguan': ax[k].set_ylim(60,120)
  ax[2].set_xlabel('waktu sejak step pertama (s)' if jenis=='step' else 'waktu sejak pulsa pertama (s)'); plt.tight_layout()
  plt.savefig(os.path.join(out,f'tahap6_sim_vs_alat_{jenis}_th05.png'),dpi=130)
with open(os.path.join(out,'tahap6_sim_vs_alat_th05.csv'),'w',newline='') as f:
  w=csv.writer(f,delimiter=';'); w.writerow(['skema','uji','gesekan statis sim (V)','setpoint (deg)','galat akhir alat run1 (deg)','galat akhir sim (deg)']); w.writerows(rows)
for x in rows: print(x)
