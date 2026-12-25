function out = simulasi_lqg(K, p, r, Tsim, Ts, Vmax, s)
%SIMULASI_LQG Simulasi kendali posisi motor DC dengan umpan balik terukur.
%   Plant NONLINIER sama dengan tahap 4 (gesekan Coulomb + statis, saturasi),
%   pengendali digital ZOH tiap Ts. Sensor dimodelkan seperti di alat:
%     - encoder jalur A saja, N pulsa/putaran (kuantisasi 2*pi/N). Hitungan tepi
%       tidak tahu arah, jadi tiap sampel: theta_enc += arah * |delta pulsa| * 2*pi/N
%       dengan arah dari tanda estimasi omega (s.arah = 'estimasi'), tanda tacho
%       sampel sebelumnya (s.arah = 'tacho'), atau arah sejati
%       (s.arah = 'ideal', setara encoder kuadratur).
%       Ditambah galat jitter waktu loop: omega * s.sigT * randn (dari data PRBS).
%     - tacho: omega + noise Gaussian std sqrt(s.Rt).
%   s.mode:
%     'lqg'   : V = -K (xh - [r;0]), xh dari Kalman filter (gain s.M, model s.Ad, s.Bd)
%     'mentah': V = -K (y - [r;0]), pengukuran langsung tanpa filter
%   Input model estimator memakai kompensasi Coulomb: u_eff = V - s.Vc*arah(omega_hat).
%   s.seed : seed noise (supaya perbandingan adil).

    rng(s.seed);
    h = 1e-4; N = round(Tsim/h); mUpd = round(Ts/h);
    a = (p.b + p.Kt*p.Ke/p.R)/p.J; g = p.Kt/(p.R*p.J); c = p.Tc/p.J;
    q = 2*pi/s.Nenc;
    th = 0; w = 0; V = 0;
    thEnc = 0; cntPrev = 0;
    xh = [0; 0]; uPrev = 0;
    out.t = (0:N-1).'*h;
    out.theta = zeros(N,1); out.omega = zeros(N,1); out.V = zeros(N,1);
    out.thHat = zeros(N,1); out.wHat = zeros(N,1); out.thEnc = zeros(N,1); out.wTach = zeros(N,1);
    yw = 0;
    for k = 1:N
        if mod(k-1, mUpd) == 0
            % --- sensor ---
            cnt = floor(th / q);
            dPulsa = abs(cnt - cntPrev); cntPrev = cnt;
            if strcmp(s.arah, 'ideal')
                thEnc = cnt * q;
            else
                if strcmp(s.mode, 'lqg') && strcmp(s.arah, 'estimasi'), wRef = xh(2); else, wRef = yw; end
                arah = sign(wRef); if arah == 0, arah = sign(V); end
                if arah == 0, arah = 1; end
                thEnc = thEnc + arah * dPulsa * q;
            end
            yw = w + sqrt(s.Rt) * randn;
            y = [thEnc + w * s.sigT * randn; yw];
            % --- estimator + kendali ---
            if strcmp(s.mode, 'lqg')
                xh = s.Ad * xh + s.Bd * uPrev;
                xh = xh + s.M * (y - xh);
                xf = xh;
            else
                xf = y;
            end
            V = -K * (xf - [r; 0]);
            V = min(max(V, -Vmax), Vmax);
            uPrev = V - s.Vc * sign(xf(2)) * (abs(xf(2)) > 5);
        end
        % --- plant nonlinier ---
        Tm = g*V;
        if abs(w) < 0.5 && abs(Tm) <= c
            dw = -a*w;
        else
            dw = Tm - a*w - c*sign(w + (w == 0)*sign(Tm));
        end
        w = w + h*dw; th = th + h*w;
        out.theta(k) = th; out.omega(k) = w; out.V(k) = V;
        out.thHat(k) = xh(1); out.wHat(k) = xh(2); out.thEnc(k) = thEnc; out.wTach(k) = yw;
    end
end
