function out = simulasi_tracking(g, p, rFun, dFun, Tsim, s)
%SIMULASI_TRACKING Simulasi kendali posisi dengan gain tracking Stengel.
%   Plant nonlinier sama dengan tahap 4-6 (Coulomb, gesekan statis, saturasi),
%   integrasi h = 0,1 ms, pengendali digital ZOH tiap s.Ts (seperti VI).
%   Hukum kendali (semua skema):  V = CF*r - CB*x - CI*z
%       g.CB (1x2), g.CF (skalar), g.CI (skalar, 0 = tanpa integrator)
%       z(k+1) = z(k) + Ts*(theta_enc - r)  (integral galat keluaran terukur, Stengel PI LQ),
%       anti-windup: integrasi ditahan saat V saturasi dan galat memperdalam saturasi.
%       g.wBand (rad/s, opsional): integrasi bersyarat, z hanya diintegrasikan bila |omega| <= wBand
%       (omega dari umpan balik yang dipakai). Mencegah z menumpuk selama motor bergerak di transien
%       step (penyebab overshoot), tetapi tetap aktif saat motor tertahan gesekan statis. Inf = selalu.
%   s.mode : 'ideal' (state sejati, tanpa noise), 'lqr' (theta encoder + omega tacho langsung),
%            'lqg' (x dari Kalman s.Ad, s.Bd, s.M).
%   Sensor seperti VI: encoder jalur A (s.Nenc), arah dari tanda tacho (deadband 1 rad/s),
%   jitter s.sigT, tacho + noise std sqrt(s.Rt).
%   dFun(t): gangguan tegangan setara (V) yang ditambahkan ke input plant, tidak diketahui
%   pengendali (mewakili torsi beban/tangan: Td = Kt/R * d).
%   s.Vstat: ambang gesekan statis setara tegangan (motor diam tetap diam bila |V+d| <= Vstat).
    rng(s.seed);
    h = 1e-4; N = round(Tsim/h); mUpd = round(s.Ts/h);
    a = (p.b + p.Kt*p.Ke/p.R)/p.J; gg = p.Kt/(p.R*p.J); c = p.Tc/p.J; cs = gg*s.Vstat;
    q = 2*pi/s.Nenc; Vmax = s.Vmax; Ts = s.Ts;
    th = 0; w = 0; V = 0; z = 0;
    thEnc = 0; cntPrev = 0; arah = 1; xh = [0; 0]; uPrev = 0; yw = 0;
    out.t = (0:N-1).'*h;
    z0 = zeros(N,1);
    out.theta = z0; out.omega = z0; out.V = z0; out.thHat = z0; out.wHat = z0;
    out.thEnc = z0; out.wTach = z0; out.z = z0; out.r = z0; out.d = z0;
    for k = 1:N
        tk = (k-1)*h; r = rFun(tk); d = dFun(tk);
        if mod(k-1, mUpd) == 0
            % --- sensor (seperti VI) ---
            cnt = floor(th / q);
            dPulsa = abs(cnt - cntPrev); cntPrev = cnt;
            if yw > 1, arah = 1; elseif yw < -1, arah = -1; end
            if strcmp(s.mode, 'ideal')
                y = [th; w];
            else
                thEnc = thEnc + arah * dPulsa * q;
                yw = w + sqrt(s.Rt) * randn;
                y = [thEnc + w * s.sigT * randn; yw];
            end
            % --- umpan balik state ---
            switch s.mode
                case 'lqg'
                    xh = s.Ad * xh + s.Bd * uPrev;
                    xh = xh + s.M * (y - xh);
                    x = xh;
                otherwise
                    x = y; xh = y;
            end
            % --- hukum kendali tracking ---
            ez = y(1) - r;
            V = g.CF*r - g.CB*x - g.CI*z;
            if isfield(g, 'wBand'), wb = g.wBand; else, wb = Inf; end
            if g.CI ~= 0 && abs(x(2)) <= wb
                if (abs(V) <= Vmax) || (V > Vmax && ez > 0) || (V < -Vmax && ez < 0)
                    z = z + ez*Ts;
                end
            end
            V = min(max(V, -Vmax), Vmax);
            uPrev = V - s.Vc * sign(x(2)) * (abs(x(2)) > 5);
        end
        % --- plant nonlinier ---
        Tm = gg*(V + d);
        if abs(w) < 0.5 && abs(Tm) <= cs
            w = 0; dw = 0;                                % tertahan gesekan statis
        else
            dw = Tm - a*w - c*sign(w + (w == 0)*sign(Tm));
        end
        w = w + h*dw; th = th + h*w;
        out.theta(k) = th; out.omega(k) = w; out.V(k) = V; out.z(k) = z; out.r(k) = r; out.d(k) = d;
        out.thHat(k) = xh(1); out.wHat(k) = xh(2); out.thEnc(k) = thEnc; out.wTach(k) = yw;
    end
    if strcmp(s.mode, 'ideal'), out.thEnc = out.theta; end
end
