function out = simulasi_kecepatan(c, p, tRef, rRef, Tsim, Ts, Vmax, s)
%SIMULASI_KECEPATAN Simulasi kendali kecepatan LQI (+ Kalman) pada plant NONLINIER.
%   Plant: J dw/dt = (Kt/R) V - (b + Kt*Ke/R) w - Tc*sign(w)  (+ gesekan statis), sama dengan tahap 4.
%   Pengendali digital ZOH tiap Ts, seperti di LabVIEW:
%       e = w_f - r,   V = -c.K1*e - c.Ki*z,   saturasi +/- Vmax
%       z = z + e*Ts hanya bila tidak saturasi ke arah yang sama (anti-windup)
%   w_f = estimasi Kalman (s.mode = 'lqg') atau tacho langsung (s.mode = 'mentah').
%   Referensi bertingkat: r = rRef(j) untuk t >= tRef(j).
%   Sensor: tacho = w + noise std sqrt(s.Rt).  Estimator: wp = Ad*w + Bd*u_prev; w = wp + M*(y - wp),
%   u_prev = V - s.Vc*sign(w)*(|w| > 5) (kompensasi Coulomb di model estimator).

    rng(s.seed);
    h = 1e-4; N = round(Tsim/h); mUpd = round(Ts/h);
    a = (p.b + p.Kt*p.Ke/p.R)/p.J; g = p.Kt/(p.R*p.J); cc = p.Tc/p.J;
    w = 0; V = 0; z = 0; wh = 0; uPrev = 0; wf = 0; y = 0;
    out.t = (0:N-1).'*h; out.w = zeros(N,1); out.V = zeros(N,1); out.r = zeros(N,1);
    out.wh = zeros(N,1); out.y = zeros(N,1);
    for k = 1:N
        tk = (k-1)*h;
        r = rRef(find(tRef <= tk, 1, 'last'));
        if mod(k-1, mUpd) == 0
            y = w + sqrt(s.Rt)*randn;
            if strcmp(s.mode, 'lqg')
                wp = s.Ad*wh + s.Bd*uPrev;
                wh = wp + s.M*(y - wp);
                wf = wh;
            else
                wf = y;
            end
            e = wf - r;
            V = -c.K1*e - c.Ki*z;
            Vs = min(max(V, -Vmax), Vmax);
            if Vs == V || sign(e) == sign(V)      % anti-windup: integrasi berhenti bila memperdalam saturasi
                z = z + e*Ts;
            end
            V = Vs;
            uPrev = V - s.Vc*sign(wf)*(abs(wf) > 5);
        end
        Tm = g*V;
        if abs(w) < 0.5 && abs(Tm) <= cc
            dw = -a*w;
        else
            dw = Tm - a*w - cc*sign(w + (w == 0)*sign(Tm));
        end
        w = w + h*dw;
        out.w(k) = w; out.V(k) = V; out.r(k) = r; out.wh(k) = wh; out.y(k) = y;
    end
end
