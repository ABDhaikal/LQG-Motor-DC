import numpy as np, matplotlib
matplotlib.use('Agg'); import matplotlib.pyplot as plt
plt.rcParams.update({'font.family':'DejaVu Sans','font.size':11,'axes.spines.top':False,'axes.spines.right':False,'axes.grid':True,'grid.color':'#DDE5E8','grid.linewidth':0.7,'axes.edgecolor':'#5A6B75','axes.labelcolor':'#1B1F24','xtick.color':'#5A6B75','ytick.color':'#5A6B75','legend.frameon':False})
TEAL='#0F6E7A'; ORG='#E07A2E'; NAVY='#0F2E3D'; GRY='#8A9AA3'; SH='#F6E3D3'
D=180/np.pi; base='/mnt/user-data/uploads/tugas 2/6. implementasi LQG LabVIEW/2. Data mentah/'
# ---- step
d=np.loadtxt(base+'uji6_lqg_2026-12-18_run1_30deg_90deg_0deg.txt'); t,r,V,i,w,te,th,wh=d[:,:8].T
steps=[(6.044,'0° → 30°',0,30),(13.409,'30° → 90°',30,90),(17.605,'90° → 0°',90,0)]
fig,ax=plt.subplots(2,3,figsize=(9.6,7.6),sharex=True)
for j,(t0,tt,a,b) in enumerate(steps):
  m=(t>=t0-0.02)&(t<=t0+0.5); x=t[m]-t0
  A=ax[0,j]; A.plot(x,r[m]*D,':',color=NAVY,lw=1.4,label='setpoint'); A.plot(x,te[m]*D,color=TEAL,lw=2,label='encoder'); A.plot(x,th[m]*D,'--',color=ORG,lw=1.6,label='estimasi Kalman')
  A.set_title(tt,fontsize=13,fontweight='bold',color=NAVY)
  if j==0: A.set_ylabel('Posisi θ (°)'); A.legend(loc='lower right',fontsize=9.5)
  B=ax[1,j]; B.plot(x,V[m],color=NAVY,lw=1.6,label='Vm'); B.plot(x,w[m]/20,color=GRY,lw=1.1,label='ω tacho / 20'); B.set_ylim(-11,11); B.set_xlabel('Waktu sejak step (s)')
  if j==0: B.set_ylabel('Vm (V), ω/20 (rad/s)'); B.legend(loc='lower right',fontsize=9.5)
fig.tight_layout(); fig.savefig('step.png',dpi=170)
# ---- gangguan
d=np.loadtxt(base+'uji6_lqg_2026-12-18_run2_gangguan_setpoint90.txt'); t,r,V,i,w,te,th,wh=d[:,:8].T
ev=[('G1',(2.6,4.76),(2.4,6.85),4.765,'tekan turun'),('G2',(6.85,8.84),(6.65,10.0),8.842,'tekan turun'),('G3',(10.0,11.54),(9.8,13.0),11.548,'dorong naik'),('G4',(13.0,14.74),(12.8,15.5),14.744,'dorong naik'),('G5',(15.5,15.95),(15.3,17.5),15.957,'tekan turun')]
def panel(ax3,m,hold_list,label=True,rel=None):
  for n,h,*_ in hold_list:
    for A in ax3: A.axvspan(h[0],h[1],color=SH,lw=0)
    if label: ax3[0].text((h[0]+h[1])/2,158,n,ha='center',va='bottom',fontsize=11,fontweight='bold',color=ORG)
  if rel is not None:
    for A in ax3: A.axvline(rel,color=ORG,lw=1.2,ls='-.')
  A=ax3[0]; A.plot(t[m],r[m]*D,':',color=NAVY,lw=1.4,label='setpoint'); A.plot(t[m],te[m]*D,color=TEAL,lw=1.8,label='encoder'); A.plot(t[m],th[m]*D,'--',color=ORG,lw=1.3,label='estimasi Kalman'); A.set_ylabel('θ (°)'); A.set_ylim(-5,170)
  B=ax3[1]; B.plot(t[m],V[m],color=NAVY,lw=1.4); B.set_ylabel('Vm (V)'); B.set_ylim(-11,11)
  C=ax3[2]; C.plot(t[m],w[m],color=GRY,lw=0.9,label='tacho'); C.plot(t[m],wh[m],color=ORG,lw=1.4,label='estimasi Kalman'); C.set_ylabel('ω (rad/s)'); C.set_xlabel('t (s)')
fig,ax=plt.subplots(3,1,figsize=(10,7.4),sharex=True,gridspec_kw={'height_ratios':[1.4,1,1]})
m=t<=17.6; panel(ax,m,ev)
ax[0].text(1.06,158,'step\nawal',ha='center',va='bottom',fontsize=9,color=NAVY)
ax[0].legend(loc='upper left',bbox_to_anchor=(0.0,0.93),fontsize=9.5,ncol=3); ax[2].legend(loc='lower left',fontsize=9.5,ncol=2); ax[2].set_ylim(-30,65)
fig.tight_layout(); fig.savefig('gangguan_all.png',dpi=170)
for n,h,win,rel,desc in ev:
  fig,ax=plt.subplots(3,1,figsize=(8.6,7.0),sharex=True,gridspec_kw={'height_ratios':[1.4,1,1]})
  m=(t>=win[0])&(t<=win[1]); panel(ax,m,[(n,h)],label=False,rel=rel)
  ax[0].set_title(f'{n}: piringan di{desc.split()[0]} {desc.split()[1]}, dilepas t = {rel:.2f} s',fontsize=12,fontweight='bold',color=NAVY,loc='left')
  ax[0].legend(loc='best',fontsize=9.5); ax[2].legend(loc='best',fontsize=9.5)
  lo,hi=te[m].min()*D,te[m].max()*D; ax[0].set_ylim(min(lo,80)-8,max(hi,95)+8)
  ax[2].set_ylim(min(w[m].min(),wh[m].min())-4,max(w[m].max(),wh[m].max())+4)
  fig.tight_layout(); fig.savefig(f'{n}.png',dpi=170)
print('ok')
