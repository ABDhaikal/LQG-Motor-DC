import sys,os,numpy as np
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
from matplotlib.patches import Patch
D=sys.argv[1]; O=sys.argv[2]
NM={'LQR':'LQR','LQG':'LQG','LQGPI':'LQG + PI LQ'}; CS={'LQR':'#d62728','LQG':'#1f77b4','LQGPI':'#2ca02c'}
RC=['#1f77b4','#ff7f0e','#2ca02c']
def load(f):
    return np.array([[float(x.replace(',','.')) for x in l.split()] for l in open(f) if l.strip() and len(l.split())>=9])
def get(s,j,n):
    d=load(os.path.join(D,f'uji9_th05_{s}_{j}_run{n}.txt')); return d[:,0],d[:,1],d[:,2],d[:,5],d[:,8]
def pulses(t,vg):
    on=np.abs(vg)>0.5; ed=np.flatnonzero(np.diff(on.astype(int)))+1
    return [(t[a],t[b],np.sign(vg[a])) for a,b in zip(ed[::2],ed[1::2])]
def holds(t,r,th):
    e=np.degrees(th-r); ch=np.flatnonzero(np.diff(r))+1; t1=t[ch[-1]]+3 if len(ch) else 0
    big=(np.abs(e)>3)&(t>t1); out=[]; i=0
    idx=np.flatnonzero(np.diff(big.astype(int)))+1
    if big[0]: idx=np.r_[0,idx]
    if big[-1]: idx=np.r_[idx,len(t)-1]
    for a,b in zip(idx[::2],idx[1::2]):
        if t[b]-t[a]>0.3 and np.abs(e[a:b]).max()>15: out.append((t[a],t[b],np.sign(e[a:b][np.argmax(np.abs(e[a:b]))])))
    return out
def shade(ax,spans,kind):
    for a,b,sg in spans:
        for x in ax: x.axvspan(a,b,color=('#f4b6b6' if sg>0 else '#b6cdf4'),alpha=.45,lw=0)
def leg_shade(kind):
    if kind=='gangguan': return [Patch(color='#f4b6b6',alpha=.6,label='gangguan +3 V'),Patch(color='#b6cdf4',alpha=.6,label='gangguan −3 V')]
    return [Patch(color='#f4b6b6',alpha=.6,label='diputar naik & ditahan'),Patch(color='#b6cdf4',alpha=.6,label='diputar turun & ditahan')]
def per_scheme(j,s,runs):
    fig,ax=plt.subplots(2,1,figsize=(7,7.4),sharex=True,gridspec_kw={'height_ratios':[3,2]})
    spans=None
    for n in runs:
        t,r,V,th,vg=get(s,j,n)
        if j=='step': ch=np.flatnonzero(np.diff(r))+1; t0=t[ch[0]]
        elif j=='gangguan': t0=pulses(t,vg)[0][0]
        else: t0=t[np.flatnonzero(np.diff(r))[0]+1]
        lab=f'run {n}' if len(runs)>1 else 'θ alat'
        ax[0].plot(t-t0,np.degrees(th),color=RC[n-1],lw=1.1,label=lab); ax[1].plot(t-t0,V,color=RC[n-1],lw=.8)
        if n==runs[0]:
            ax[0].plot(t-t0,np.degrees(r),'k--',lw=.8,label='setpoint')
            if j=='gangguan': spans=[(a-t0,b-t0,sg) for a,b,sg in pulses(t,vg)]
            if j=='tangan': spans=[(a-t0,b-t0,sg) for a,b,sg in holds(t,r,th)]
    if spans: shade(ax,spans,j)
    h,l=ax[0].get_legend_handles_labels(); 
    if spans: h+=leg_shade(j)
    ax[0].legend(handles=h,fontsize=8,loc='lower right' if j!='step' else 'upper left')
    if j=='gangguan': ax[0].set_ylim(60,120); ax[0].set_xlim(-4,None)
    ax[0].set_ylabel('θ (derajat)'); ax[1].set_ylabel('Vm kendali (V)'); ax[1].set_ylim(-11,11)
    ax[1].set_xlabel({'step':'waktu sejak step pertama (s)','gangguan':'waktu sejak pulsa pertama (s)','tangan':'waktu sejak step ke 90° (s)'}[j])
    ttl={'step':'uji step tanpa gangguan','gangguan':'gangguan tegangan ±3 V','tangan':'gangguan tangan'}[j]
    ax[0].set_title(f'{NM[s]}: {ttl}'+(' (3 run)' if len(runs)>1 else ' (1 run)'))
    for x in ax: x.grid(alpha=.3)
    plt.tight_layout(); fn=os.path.join(O,f'fig_{j}_{s}.png'); plt.savefig(fn,dpi=130); plt.close()
def compare(j):
    fig,ax=plt.subplots(2,1,figsize=(7,7.4),sharex=(j!='tangan'),gridspec_kw={'height_ratios':[3,2]})
    spans=None
    for s in ['LQR','LQG','LQGPI']:
        t,r,V,th,vg=get(s,j,1)
        if j=='step': t0=t[np.flatnonzero(np.diff(r))[0]+1]
        elif j=='gangguan': t0=pulses(t,vg)[0][0]; spans=[(a-t0,b-t0,sg) for a,b,sg in pulses(t,vg)] if s=='LQR' else spans
        else: t0=t[np.flatnonzero(np.diff(r))[0]+1]
        ax[0].plot(t-t0,np.degrees(th),color=CS[s],lw=1.2,label=NM[s])
        ax[1].plot(t-t0,np.degrees(th-r),color=CS[s],lw=1.1)
        if s=='LQR': ax[0].plot(t-t0,np.degrees(r),'k--',lw=.8,label='setpoint')
    if j=='gangguan' and spans: shade(ax,spans,j)
    h,l=ax[0].get_legend_handles_labels()
    if j=='gangguan': h+=leg_shade(j)
    ax[0].legend(handles=h,fontsize=8,loc='lower right' if j!='step' else 'upper left')
    if j=='gangguan': ax[0].set_ylim(60,120); ax[0].set_xlim(-4,None)
    ax[1].axhspan(-1,1,color='#cccccc',alpha=.5,lw=0); ax[1].set_ylim(-10,10); ax[1].set_ylabel('galat θ − r (derajat)\n(pita abu = ±1°)')
    ax[0].set_ylabel('θ (derajat)'); ax[1].set_xlabel({'step':'waktu sejak step pertama (s)','gangguan':'waktu sejak pulsa pertama (s)','tangan':'waktu sejak step ke 90° (s)'}[j])
    ax[0].set_title('Komparasi tiga skema (run 1): '+{'step':'uji step','gangguan':'gangguan tegangan','tangan':'gangguan tangan (waktu putar beda tiap skema)'}[j])
    for x in ax: x.grid(alpha=.3)
    plt.tight_layout(); plt.savefig(os.path.join(O,f'fig_{j}_komparasi.png'),dpi=130); plt.close()
for s in ['LQR','LQG','LQGPI']:
    per_scheme('step',s,[1,2,3]); per_scheme('gangguan',s,[1,2,3]); per_scheme('tangan',s,[1])
for j in ['step','gangguan']: compare(j)
# tangan comparison: 3 stacked with own shading
fig,ax=plt.subplots(3,1,figsize=(7,7.4),sharex=True)
for k,s in enumerate(['LQR','LQG','LQGPI']):
    t,r,V,th,vg=get(s,'tangan',1); t0=t[np.flatnonzero(np.diff(r))[0]+1]
    sp=[(a-t0,b-t0,sg) for a,b,sg in holds(t,r,th)]; shade([ax[k]],sp,'tangan')
    ax[k].plot(t-t0,np.degrees(th-r),color=CS[s],lw=1.1); ax[k].axhspan(-1,1,color='#999999',alpha=.4,lw=0)
    ax[k].set_ylim(-60,60); ax[k].set_ylabel('galat (derajat)'); ax[k].set_title(NM[s]+': galat θ − 90°',fontsize=10); ax[k].grid(alpha=.3)
ax[0].legend(handles=leg_shade('tangan')+[Patch(color='#999999',alpha=.5,label='pita ±1°')],fontsize=8,loc='upper right')
ax[2].set_xlabel('waktu sejak step ke 90° (s)'); plt.tight_layout(); plt.savefig(os.path.join(O,'fig_tangan_komparasi.png'),dpi=130); plt.close()
for s in ['LQR','LQG','LQGPI']:
    t,r,V,th,vg=get(s,'tangan',1); t0=t[np.flatnonzero(np.diff(r))[0]+1]; print(s,[(round(a-t0,2),round(b-t0,2),sg) for a,b,sg in holds(t,r,th)])
