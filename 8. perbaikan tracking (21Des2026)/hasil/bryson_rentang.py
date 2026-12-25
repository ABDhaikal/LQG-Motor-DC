import numpy as np, matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt, scipy.linalg as sl
Ad=np.array([[1,0.004893],[0,0.957423]]);Bd=np.array([0.003526,1.400383])
def K_of(th):
    Q=np.diag([1/th**2,1e-4]);R=np.array([[0.01]]);S=sl.solve_discrete_are(Ad,Bd[:,None],Q,R)
    return np.linalg.solve(R+Bd[None,:]@S@Bd[:,None],Bd[None,:]@S@Ad).ravel()
def sim(K,r,N=60):
    x=np.zeros(2); E=[];W=[];U=[]
    for k in range(N):
        u=K[0]*r-K@x; U.append(abs(u)); us=np.clip(u,-10,10); E.append(abs(r-x[0])); x=Ad@x+Bd*us; W.append(abs(x[1]))
    return np.array(E),np.array(W),np.array(U)
fig,ax=plt.subplots(3,2,figsize=(11,7.2),sharex=True,sharey='row')
t=np.arange(60)*5
for c,st in enumerate([30,90]):
    for th,col,ls,lab in [(0.5,'#d62728','-','θmax = 0,5 (dipakai)'),(np.pi/2,'#1f77b4','--','θmax = π/2 (pembanding)')]:
        K=K_of(th); E,W,U=sim(K,np.radians(st))
        for rr,(y,m) in enumerate([(E,th),(W,100),(U,10)]):
            ax[rr,c].step(t,y/m,where='post',color=col,ls=ls,lw=1.6,label=lab)
    for rr in range(3):
        a=ax[rr,c]; a.axhspan(0,1,color='#c8e6c9',alpha=.6,lw=0); a.axhline(1,color='#2e7d32',lw=1)
        a.grid(alpha=.3); a.set_ylim(0,3.3); a.set_xlim(-5,150)
    ax[0,c].set_title(f'Step {st}°',fontsize=12)
ax[0,0].set_ylabel('|galat θ| / θmax'); ax[1,0].set_ylabel('|ω| / ωmax'); ax[2,0].set_ylabel('|Vm diminta| / Vmax')
ax[2,0].set_xlabel('waktu (ms)'); ax[2,1].set_xlabel('waktu (ms)')
h,l=ax[0,0].get_legend_handles_labels()
from matplotlib.patches import Patch
fig.legend(h+[Patch(color='#c8e6c9',label='masuk rentang Bryson (rasio ≤ 1)')],l+['masuk rentang Bryson (rasio ≤ 1)'],loc='lower center',ncol=3,fontsize=9,frameon=False)
plt.tight_layout(rect=[0,0.05,1,1]); plt.savefig('/tmp/f3/fig_bryson_rentang.png',dpi=130)
for th in [0.5,np.pi/2]:
    K=K_of(th)
    for st in [30,90]:
        E,W,U=sim(K,np.radians(st)); print(th,st,'e',round(E.max()/th,2),'w',round(W.max()/100,2),'u',round(U.max()/10,2),'ms over u',(U>10).sum()*5,'ms over e',(E>th).sum()*5)
