import html, itertools
cid = itertools.count(10)
def esc(s): return html.escape(s, quote=True)
class Page:
    def __init__(s, name): s.name=name; s.cells=[]
    def text(s, x,y,w,h, v, size=15, bold=False, align="left", color="#000000"):
        i=next(cid); st=f"text;html=1;whiteSpace=wrap;align={align};verticalAlign=middle;fontSize={size};fontColor={color};"+("fontStyle=1;" if bold else "")
        s.cells.append(f'<mxCell id="{i}" value="{esc(v)}" style="{st}" vertex="1" parent="1"><mxGeometry x="{x}" y="{y}" width="{w}" height="{h}" as="geometry"/></mxCell>'); return i
    def box(s, x,y,w,h, v="", fill="#ffffff", stroke="#333333", size=15, rounded=1, dashed=0, shape=""):
        i=next(cid); st=f"rounded={rounded};whiteSpace=wrap;html=1;fillColor={fill};strokeColor={stroke};fontSize={size};absoluteArcSize=1;arcSize=18;dashed={dashed};"+shape
        s.cells.append(f'<mxCell id="{i}" value="{esc(v)}" style="{st}" vertex="1" parent="1"><mxGeometry x="{x}" y="{y}" width="{w}" height="{h}" as="geometry"/></mxCell>'); return i
    def sum(s, x,y, r=26):
        return s.box(x,y,r,r,"","#ffffff","#333333",12,0,0,"ellipse;")
    def edge(s, a,b, label="", pts=None, exit=None, entry=None, size=13):
        i=next(cid); st="endArrow=block;endFill=1;html=1;rounded=0;strokeColor=#333333;fontSize=%d;edgeStyle=orthogonalEdgeStyle;"%size
        if exit: st+="exitX=%s;exitY=%s;exitDx=0;exitDy=0;"%exit
        if entry: st+="entryX=%s;entryY=%s;entryDx=0;entryDy=0;"%entry
        g='<mxGeometry relative="1" as="geometry">'
        if pts: g+='<Array as="points">'+"".join(f'<mxPoint x="{px}" y="{py}"/>' for px,py in pts)+'</Array>'
        g+='</mxGeometry>'
        s.cells.append(f'<mxCell id="{i}" value="{esc(label)}" style="{st}" edge="1" parent="1" source="{a}" target="{b}">{g}</mxCell>'); return i
    def xml(s):
        return f'<diagram name="{esc(s.name)}"><mxGraphModel math="1" page="0" background="#ffffff"><root><mxCell id="0"/><mxCell id="1" parent="0"/>'+"".join(s.cells)+'</root></mxGraphModel></diagram>'

BLUE="#dae8fc"; BLUEs="#6c8ebf"; GRN="#d5e8d4"; GRNs="#82b366"; ORG="#ffe6cc"; ORGs="#d79b00"; GRY="#f5f5f5"
def eq(p,x,y,w,h,tex,num,size=16):
    p.text(x,y,w,h,"$$"+tex+"$$",size)
    p.text(x+w,y,110,h,"("+num+")",14,align="right",color="#444444")
H=34
# ---------- Page 1: LQR diskret
p1=Page("LQR diskret")
L=20; W=560
p1.box(10,10,700,560,"",GRY,"#cccccc",rounded=1)
p1.text(L,18,680,28,"LQR diskret (Stengel, Subbab 6.1, kasus waktu diskret)",17,True)
p1.text(L,52,680,24,"Model diskret (ZOH, Ts = 5 ms)",14,True,color="#1f4e79")
eq(p1,L,78,W,H,r"x_{k+1}=\Phi x_k+\Gamma u_k","6.1-46")
p1.text(L,116,680,24,"Fungsi biaya kuadratik",14,True,color="#1f4e79")
eq(p1,L,142,W,48,r"J=\lim_{k_f\to\infty}\frac{1}{2k_f}\sum_{k=0}^{k_f}\left(x_k^TQx_k+u_k^TRu_k\right)","6.1-47")
p1.text(L,196,680,24,"Hukum kendali optimal",14,True,color="#1f4e79")
eq(p1,L,222,W,H,r"u_k=-(R+\Gamma^TS\Gamma)^{-1}\Gamma^TS\Phi\,x_k=-C\,x_k","6.1-48")
p1.text(L,262,680,24,"S dari persamaan aljabar Riccati diskret (DARE)",14,True,color="#1f4e79")
eq(p1,L,288,W,H,r"0=\Phi^TS\Phi-S+Q-\Phi^TS\Gamma(R+\Gamma^TS\Gamma)^{-1}\Gamma^TS\Phi","6.1-50a")
p1.text(L,334,680,24,"Bobot Bryson (θmax = 0,5 rad, ωmax = 100 rad/s, Vmax = 10 V)",14,True,color="#1f4e79")
eq(p1,L,360,W+110,H,r"Q=\mathrm{diag}\!\left(\tfrac{1}{\theta_{max}^2},\tfrac{1}{\omega_{max}^2}\right)=\mathrm{diag}(4,\;10^{-4}),\quad R=\tfrac{1}{V_{max}^2}=0.01","")
p1.text(L,408,680,24,"Matriks sistem (dari model tahap 3)",14,True,color="#1f4e79")
eq(p1,L,434,W+110,44,r"\Phi=\begin{bmatrix}1&0.004893\\0&0.957423\end{bmatrix},\quad \Gamma=\begin{bmatrix}0.003526\\1.400383\end{bmatrix}","")
p1.text(L,490,680,60,"Catatan: pada buku, C adalah matriks gain umpan balik (di slide lain ditulis K). Pada model state space, C = I₂ adalah matriks keluaran.",12,color="#555555")
# right: result
p1.box(730,10,540,560,"",GRN,GRNs)
p1.text(745,18,510,28,"Hasil (dihitung dengan dlqr)",17,True)
p1.text(745,64,510,50,"$$C=K=\\begin{bmatrix}15.50&0.312\\end{bmatrix}$$",20,align="center")
p1.text(745,130,510,40,"$$z_{1,2}=0.733\\pm0.193j\\;\\;(s=-55.4\\pm51.5j\\;\\mathrm{rad/s})$$",15,align="center")
p1.text(745,190,510,140,"• θmax = π/2 (K = [5,50 0,187]) sudah diuji di alat 21-12: gesekan statis alat ≈ 2 V, motor macet di step 30° (galat 18–22°).\n• θmax = 0,5: K₁ tiga kali lebih besar, gesekan tertembus pada galat ≈ 7°.\n• Konsekuensi: Vm saturasi 10 V sesaat di awal step 90° (simulasi 15 ms, alat 10–25 ms).".replace("\n","<br>"),14)
p1.text(745,350,510,40,"Pembanding (desain sebelumnya):",14,True)
p1.text(745,385,510,40,"$$K_{kontinu,lama}=[20\\;\\;0.358],\\quad K_{\\theta max=\\pi/2}=[5.50\\;\\;0.187]$$",15,align="center")

# ---------- Page 2: set point tidak nol
p2=Page("Set point tidak nol")
p2.box(10,10,700,640,"",GRY,"#cccccc")
p2.text(L,18,680,28,"Regulator set point tidak nol (Stengel, Subbab 6.2)",17,True)
p2.text(L,52,680,24,"1. Titik setimbang dari perintah y* (gangguan w* = 0)",14,True,color="#1f4e79")
eq(p2,L,80,W,48,r"\begin{bmatrix}F&G\\H_x&H_u\end{bmatrix}\begin{bmatrix}x^*\\u^*\end{bmatrix}=A\begin{bmatrix}x^*\\u^*\end{bmatrix}=\begin{bmatrix}0\\y^*\end{bmatrix}","6.2-7b")
p2.text(L,132,680,22,"Versi diskret (x* tetap ⇒ x* = Φx* + Γu*):",13,color="#444444")
eq(p2,L,156,W,48,r"\begin{bmatrix}\Phi-I&\Gamma\\H_x&H_u\end{bmatrix}\begin{bmatrix}x^*\\u^*\end{bmatrix}=\begin{bmatrix}0\\y^*\end{bmatrix}","diskret")
eq(p2,L,210,W,48,r"B=\begin{bmatrix}B_{11}&B_{12}\\B_{21}&B_{22}\end{bmatrix}=A^{-1},\qquad x^*=B_{12}\,y^*,\quad u^*=B_{22}\,y^*","6.2-11 s.d. 13")
p2.text(L,266,680,24,"2. Regulator untuk simpangan terhadap titik setimbang",14,True,color="#1f4e79")
eq(p2,L,292,W,H,r"u(t)=u^*-C\,[x(t)-x^*]","6.2-33b")
eq(p2,L,330,W,H,r"u(t)=C_F\,y^*-C_B\,x(t)","6.2-34")
eq(p2,L,368,W,H,r"C_F=B_{22}+C\,B_{12},\qquad C_B=C","6.2-35, 36")
p2.text(L,412,680,24,"3. Untuk motor DC (y = θ, H = [1 0], H_u = 0)",14,True,color="#1f4e79")
eq(p2,L,438,W+110,44,r"B_{12}=\begin{bmatrix}1\\0\end{bmatrix},\;B_{22}=0\;\Rightarrow\;x^*=\begin{bmatrix}r\\0\end{bmatrix},\;u^*=0,\;C_F=K_1=15.4966","")
p2.text(L,492,680,150,"Karena plant punya integrator (posisi), motor diam di setpoint tanpa tegangan tunak (u* = 0). Akibatnya C_F sama dengan K₁. Hukum kendali lama u = −K(x − [r; 0]) secara angka sama, tetapi C_F kini diturunkan dari titik setimbang sesuai buku, bukan ditebak.",13,color="#333333")
# right: block diagram (Fig 6.2-3 style) for LQR and LQG
p2.box(730,10,540,640,"",BLUE,BLUEs)
p2.text(745,18,510,28,"Diagram blok (mengikuti Gambar 6.2-3)",17,True)
r_in=p2.text(745,120,40,30,"r",16,True,align="center")
cf=p2.box(800,115,80,40,"C<sub>F</sub>",ORG,ORGs,16)
sm=p2.sum(912,122)
pl=p2.box(975,110,120,50,"Motor DC",GRN,GRNs,15)
out=p2.text(1180,120,80,30,"θ, ω",15,align="center")
kal=p2.box(1010,215,120,46,"Kalman<br>(hanya LQG)","#ffffff",BLUEs,13,dashed=1)
cb=p2.box(880,218,90,40,"C<sub>B</sub> = K",ORG,ORGs,14)
p2.edge(r_in,cf); p2.edge(cf,sm,"+"); p2.edge(sm,pl,"u")
p2.edge(pl,out)
p2.edge(pl,kal,"",pts=[(1150,135),(1150,238)],exit=("1","0.5"),entry=("1","0.5"))
p2.edge(kal,cb,"x̂ / x")
p2.edge(cb,sm,"−",exit=("0.5","0"),entry=("0.5","1"))
p2.text(745,290,510,30,"Hukum kendali yang diimplementasikan (Ts = 5 ms):",14,True)
p2.text(745,325,510,40,"$$\\textbf{LQR:}\\;\\;u_k=15.4966\\,r-\\begin{bmatrix}15.4966&0.3117\\end{bmatrix}x_k$$",15)
p2.text(745,375,510,40,"$$\\textbf{LQG:}\\;\\;u_k=15.4966\\,r-\\begin{bmatrix}15.4966&0.3117\\end{bmatrix}\\hat x_k$$",15)
p2.text(745,415,510,90,"• LQR: θ dari encoder, ω dari tacho.<br>• LQG: x̂ dari Kalman; prediksi Kalman memakai u_k yang benar-benar dikirim.<br>• Batas |u| ≤ 10 V; saturasi sesaat saat step besar.",14)
p2.box(745,515,510,120,"","#ffffff",BLUEs)
p2.text(755,520,490,24,"Cek silang: Iqbal, Subbab 9.2 (gain umpan maju k_r)",13,True)
p2.text(755,546,490,40,"$$u_k=-Kx_k+k_r\\,r,\\quad k_r=\\frac{1}{T(1)},\\quad T(z)=H(zI-\\Phi+\\Gamma K)^{-1}\\Gamma$$",14,align="center")
p2.text(755,590,490,40,"$$T(1)=0.06453\\;\\Rightarrow\\;k_r=15.4966=C_F=K_1$$",14,align="center")

# ---------- Page 3: PI LQ
p3=Page("PI LQ")
p3.box(10,10,700,660,"",GRY,"#cccccc")
p3.text(L,18,680,28,"Regulator PI LQ (Stengel, Subbab 6.3, kompensasi proporsional-integral)",17,True)
p3.text(L,52,680,24,"1. State integral dari galat keluaran",14,True,color="#1f4e79")
eq(p3,L,78,W,H,r"\tilde y(t)=[H_xx(t)+H_uu(t)]-y^*","6.3-38a")
eq(p3,L,116,W,40,r"\xi(t)=\xi(0)+\int_0^t\tilde y(\tau)\,d\tau","6.3-39")
p3.text(L,162,680,24,"2. Sistem augmentasi untuk Riccati",14,True,color="#1f4e79")
eq(p3,L,188,W,48,r"\begin{bmatrix}\dot{\tilde x}\\\dot\xi\end{bmatrix}=\begin{bmatrix}F&0\\H_x&0\end{bmatrix}\begin{bmatrix}\tilde x\\\xi\end{bmatrix}+\begin{bmatrix}G\\H_u\end{bmatrix}\tilde u","6.3-40a")
p3.text(L,240,680,22,"Versi diskret (Ts = 5 ms), lalu C dihitung dengan DARE (6.1-50a):",13,color="#444444")
eq(p3,L,264,W,48,r"\begin{bmatrix}\tilde x\\\xi\end{bmatrix}_{k+1}=\begin{bmatrix}\Phi&0\\T_sH_x&1\end{bmatrix}\begin{bmatrix}\tilde x\\\xi\end{bmatrix}_k+\begin{bmatrix}\Gamma\\0\end{bmatrix}\tilde u_k","diskret")
p3.text(L,318,680,24,"3. Hukum kendali",14,True,color="#1f4e79")
eq(p3,L,344,W,H,r"\tilde u=-C_1\tilde x-C_2\,\xi","6.3-43a")
eq(p3,L,382,W,40,r"u(t)=C_Fy^*-C_Bx(t)-C_I\left\{\xi(0)+\int_0^t[y(\tau)-y^*]\,d\tau\right\}","6.3-44")
eq(p3,L,428,W,H,r"C_F=B_{22}+C_1B_{12},\quad C_B=C_1,\quad C_I=C_2","6.3-44")
p3.text(L,472,680,24,"4. Bobot (Bryson, ξmax = 0,2 rad·s)",14,True,color="#1f4e79")
eq(p3,L,498,W+110,H,r"Q'=\mathrm{diag}(4,\;10^{-4},\;25),\qquad R=0.01","")
p3.text(L,540,680,120,"Integrator membuat galat tunak nol walau ada gesekan dan model kurang tepat (Pers. 6.3-45 sampai 6.3-50). Di alat, ξ dihitung dari encoder (bukan θ̂), dan hanya diintegrasikan saat |ω̂| ≤ 5 rad/s, dengan anti-windup.",13,color="#333333")
p3.box(730,10,540,660,"",BLUE,BLUEs)
p3.text(745,18,510,28,"Diagram blok (mengikuti Gambar 6.3-1)",17,True)
r3=p3.text(745,175,40,30,"r",16,True,align="center")
s0=p3.sum(800,90)
ig=p3.box(845,85,60,36,"$$\\int$$","#ffffff","#333333",15)
ci=p3.box(925,85,60,36,"C<sub>I</sub>",ORG,ORGs,15)
cf3=p3.box(845,170,80,40,"C<sub>F</sub>",ORG,ORGs,16)
s1=p3.sum(1005,177)
pl3=p3.box(1060,165,110,50,"Motor DC",GRN,GRNs,15)
o3=p3.text(1190,175,70,30,"θ, ω",15,align="center")
k3=p3.box(1060,265,110,46,"Kalman","#ffffff",BLUEs,14)
cb3=p3.box(920,268,80,40,"C<sub>B</sub>",ORG,ORGs,15)
p3.edge(r3,cf3)
p3.edge(r3,s0,"r (−)",pts=[(813,190)],exit=("1","0.5"),entry=("0.5","1"))
p3.edge(s0,ig); p3.edge(ig,ci)
p3.edge(ci,s1,"−",pts=[(1018,103)],exit=("1","0.5"),entry=("0.5","0"))
p3.edge(cf3,s1,"+"); p3.edge(s1,pl3,"u"); p3.edge(pl3,o3)
p3.edge(pl3,k3,"",pts=[(1190,190),(1190,288)],exit=("1","0.5"),entry=("1","0.5"))
p3.edge(k3,cb3,"x̂")
p3.edge(cb3,s1,"−",pts=[(960,240),(1018,240)],exit=("0.5","0"),entry=("0.5","1"))
p3.edge(pl3,s0,"θ_enc (+)",pts=[(1115,60),(775,60),(775,103)],exit=("0.5","0"),entry=("0","0.5"))
p3.text(745,330,510,30,"Hasil DARE pada sistem augmentasi:",14,True)
p3.text(745,365,510,40,"$$C_B=\\begin{bmatrix}16.3464&0.3184\\end{bmatrix},\\;C_I=38.503,\\;C_F=16.3464$$",15,align="center")
p3.text(745,410,510,36,"$$z=0.733\\pm0.193j,\\;\\;0.9876$$",15,align="center")
p3.text(745,450,510,30,"Implementasi (LQG + integrator):",14,True)
p3.text(745,482,510,40,"$$\\xi_{k+1}=\\xi_k+T_s(\\theta_{enc,k}-r)$$",15,align="center")
p3.text(745,525,510,40,"$$u_k=16.3464\\,r-\\begin{bmatrix}16.3464&0.3184\\end{bmatrix}\\hat x_k-38.503\\,\\xi_k$$",15,align="center")
p3.text(745,575,510,80,"ξmax = 0,2 dipilih (bukan 0,05 → C_I = 151) agar integrator tidak memicu hunting stick-slip. Kutub integral z = 0,9876 (≈ −2,5 rad/s). Integrasi hanya saat |ω̂| ≤ 5 rad/s + anti-windup.",13)

open("/tmp/dio/persamaan_stengel_th05.drawio","w").write('<mxfile host="drawio">'+p1.xml()+p2.xml()+p3.xml()+'</mxfile>')
