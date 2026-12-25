function out = simulasi_skema(K, Ki, p, rFun, Tsim, Ts, Vmax, s)
%SIMULASI_SKEMA Simulasi dua skema uji posisi persis seperti Formula Node VI.
%   Plant nonlinier tahap 4/5 (Coulomb, gesekan statis, saturasi), integrasi h = 0,1 ms,
%   pengendali digital ZOH tiap Ts. Sensor seperti tahap 5 (simulasi_lqg.m):
%   encoder jalur A (N = s.Nenc), arah dari tanda tacho (deadband 1 rad/s, seperti VI),
%   jitter s.sigT, tacho + noise std sqrt(s.Rt).
%   s.mode = 'lqg' : Kalman (s.Ad, s.Bd, s.M) + V = -(K*(xh-[r;0]) + Ki*z)
%                     z += (th_enc - r)*Ts (s.zSrc = 'enc', default) atau (th_hat - r)*Ts ('est'),
%                     anti-windup: integrasi ditahan bila V saturasi
%                     dan galat mendorong lebih jauh ke saturasi, |z| <= Vmax/Ki.
%   s.mode = 'mentah': V = -K*([th_enc - r; w_tacho]) tanpa filter, Ki diabaikan.
%   s.Vstat (V, opsional): ambang gesekan statis setara tegangan. Motor diam tetap diam
%   selama |V| <= s.Vstat. Default = Tc*R/Kt (hanya Coulomb, seperti tahap 4/5).
%   Di alat motor baru berputar sekitar 1-2 V (Uji 2), jadi s.Vstat = 1 lebih realistis.
%   rFun : fungsi setpoint r(t) dalam rad.

    rng(s.seed);
    h = 1e-4; N = round(Tsim/h); mUpd = round(Ts/h);
    a = (p.b + p.Kt*p.Ke/p.R)/p.J; g = p.Kt/(p.R*p.J); c = p.Tc/p.J;
    if isfield(s, 'Vstat'), cs = g*s.Vstat; else, cs = c; end
    q = 2*pi/s.Nenc;
    th = 0; w = 0; V = 0; z = 0;
    thEnc = 0; cntPrev = 0; arah = 1;
    xh = [0; 0]; uPrev = 0; yw = 0;
    out.t = (0:N-1).'*h;
    [out.theta, out.omega, out.V, out.thHat, out.wHat, out.thEnc, out.wTach, out.z, out.r] = deal(zeros(N,1));
    for k = 1:N
        r = rFun((k-1)*h);
        if mod(k-1, mUpd) == 0
            % --- sensor (seperti VI) ---
            cnt = floor(th / q);
            dPulsa = abs(cnt - cntPrev); cntPrev = cnt;
            if yw > 1, arah = 1; elseif yw < -1, arah = -1; end
            thEnc = thEnc + arah * dPulsa * q;
            yw = w + sqrt(s.Rt) * randn;
            y = [thEnc + w * s.sigT * randn; yw];
            % --- pengendali ---
            if strcmp(s.mode, 'lqg')
                xh = s.Ad * xh + s.Bd * uPrev;
                xh = xh + s.M * (y - xh);
                e = xh(1) - r;
                V = -(K * [e; xh(2)] + Ki*z);
                if Ki > 0
                    if isfield(s, 'zSrc') && strcmp(s.zSrc, 'est'), ez = e; else, ez = y(1) - r; end
                    if (abs(V) <= Vmax) || (V > Vmax && ez > 0) || (V < -Vmax && ez < 0)
                        z = z + ez*Ts;
                    end
                    z = min(max(z, -Vmax/Ki), Vmax/Ki);
                end
                V = min(max(V, -Vmax), Vmax);
                uPrev = V - s.Vc * sign(xh(2)) * (abs(xh(2)) > 5);
            else
                V = -K * [y(1) - r; y(2)];
                V = min(max(V, -Vmax), Vmax);
            end
        end
        % --- plant nonlinier ---
        Tm = g*V;
        if abs(w) < 0.5 && abs(Tm) <= cs
            dw = -a*w;                                  % tertahan gesekan statis
            if abs(w) < 0.5, w = 0; dw = 0; end
        else
            dw = Tm - a*w - c*sign(w + (w == 0)*sign(Tm));
        end
        w = w + h*dw; th = th + h*w;
        out.theta(k) = th; out.omega(k) = w; out.V(k) = V; out.z(k) = z; out.r(k) = r;
        out.thHat(k) = xh(1); out.wHat(k) = xh(2); out.thEnc(k) = thEnc; out.wTach(k) = yw;
    end
end
