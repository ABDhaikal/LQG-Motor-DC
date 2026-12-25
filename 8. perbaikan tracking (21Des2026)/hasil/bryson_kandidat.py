import numpy as np, matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt, scipy.linalg as sl
plt.rcParams.update({'font.size':13})
a,b=8.7021,286.2139; Vc=0.473
Ad=np.array([[1,0.004893],[0,0.957423]]);Bd=np.array([0.003526,1.400383])
def K_of(th):
    Q=np.diag([1/th**2,1e-4]);R=np.array([[0.01]]);S=sl.solve_discrete_are(Ad,Bd[:,None],Q,R)
    return np.linalg.solve(R+Bd[None,:]@S@Bd[:,None],Bd[None,:]@S@Ad).ravel()
r=np.pi/2; N=120
fig,ax=plt.subplots(2,1,figsize=(8,7),sharex=True)
cols=['#7f7f7f','#1f77b4','#9467bd','#d62728','#ff7f0e']
for th,c,lab in zip([2.0,np.pi/2,1.0,0.5,0.2],cols,['2,0','π/2','1,0','0,5 (dipakai)','0,2']):
    K=K_of(th); x=[0.0,0.0]; T=[];Y=[];U=[]
    th_,w=0.0,0.0
    for k in range(N):
        u=np.clip(K[0]*r-K[0]*th_-K[1]*w,-10,10); T.append(k*5); Y.append(np.degrees(th_)); U.append(u)
        for _ in range(10):
            h=0.0005
            if w==0 and abs(u)<=Vc: continue
            sg=np.sign(w) if w!=0 else np.sign(u); wn=w+h*(-a*w+b*(u-Vc*sg))
            if w!=0 and np.sign(wn)!=np.sign(w) and abs(u)<=Vc: wn=0.0
            th_+=h*0.5*(w+wn); w=wn
    lw=3 if th==0.5 else 1.8
    ax[0].plot(T,Y,color=c,lw=lw,label=f'θmax = {lab}'); ax[1].step(T,U,where='post',color=c,lw=lw)
ax[0].axhline(90,color='k',ls='--',lw=1); ax[0].set_ylabel('θ (derajat)'); ax[0].legend(fontsize=11,loc='lower right'); ax[0].grid(alpha=.3)
ax[0].set_title('Simulasi step 90° (Vm dibatasi ±10 V, gesekan Coulomb)'); ax[1].set_xlim(-5,200)
ax[1].axhspan(-10,10,color='#c8e6c9',alpha=.4,lw=0); ax[1].set_ylabel('Vm (V)'); ax[1].set_xlabel('waktu (ms)'); ax[1].grid(alpha=.3); ax[1].set_ylim(-11,11)
plt.tight_layout(); plt.savefig('/tmp/f3/fig_bryson_kandidat.png',dpi=130)
