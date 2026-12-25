import numpy as np, scipy.linalg as sl, csv
Ad=np.array([[1,0.004893],[0,0.957423]]);Bd=np.array([[0.003526],[1.400383]])
rows=[]
for th in [2.0,np.pi/2,1.0,0.5,0.2]:
  Q=np.diag([1/th**2,1e-4]);R=np.array([[0.01]])
  S=sl.solve_discrete_are(Ad,Bd,Q,R);K=np.linalg.solve(R+Bd.T@S@Bd,Bd.T@S@Ad).ravel()
  for stepdeg in [30,90]:
    r=np.radians(stepdeg); x=np.zeros(2); umax=0; wmax=0
    for k in range(400):
      u=K[0]*r-K@x; umax=max(umax,abs(u)); x=Ad@x+Bd.ravel()*u; wmax=max(wmax,abs(x[1]))
    ok = umax<=10 and wmax<=100 and r<=th+1e-9
    rows.append([th,K[0],K[1],stepdeg,round(np.degrees(th),1),round(umax,2),round(wmax,1),'ya' if ok else 'tidak'])
for x in rows: print(x)
with open('bryson_crosscheck.csv','w',newline='') as f:
  w=csv.writer(f,delimiter=';'); w.writerow(['thetamax (rad)','K1','K2','step (deg)','thetamax (deg)','|Vm| puncak linier (V)','|omega| puncak (rad/s)','masuk rentang Bryson']); w.writerows(rows)
