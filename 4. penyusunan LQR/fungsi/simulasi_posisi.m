function out = simulasi_posisi(K, Ki, p, r, Tsim, Ts, Vmax, pakaiGesek)
%SIMULASI_POSISI Simulasi kendali posisi motor DC dengan LQR (opsional + integrator).
%   Plant nonlinier: d(theta)/dt = omega
%                    J d(omega)/dt = (Kt/R) V - (b + Kt*Ke/R) omega - Tc*sign(omega)
%   (gesekan statis: motor tetap diam bila torsi motor < Tc).
%   Pengendali digital (ZOH) diperbarui tiap Ts detik, seperti di LabVIEW:
%       V = -K*[theta - r; omega] - Ki*z,   z = integral(theta - r)
%   lalu disaturasi +/- Vmax. Integrasi plant dengan Euler langkah halus.
%   Ki = 0 berarti LQR tanpa integrator.

    h = 1e-4;  N = round(Tsim/h);  mUpd = round(Ts/h);
    th = 0; w = 0; z = 0; V = 0;
    out.t = (0:N-1).'*h; out.theta = zeros(N,1); out.omega = zeros(N,1); out.V = zeros(N,1);
    a = (p.b + p.Kt*p.Ke/p.R)/p.J;  g = p.Kt/(p.R*p.J);  c = p.Tc/p.J;
    for k = 1:N
        if mod(k-1, mUpd) == 0                       % update kendali tiap Ts
            e = th - r;
            V = -K*[e; w] - Ki*z;
            V = min(max(V, -Vmax), Vmax);
            z = z + e*Ts;
        end
        if pakaiGesek
            Tm = g*V;                                 % percepatan dari motor
            if abs(w) < 0.5 && abs(Tm) <= c
                dw = -a*w;                            % tertahan gesekan statis
            else
                dw = Tm - a*w - c*sign(w + (w == 0)*sign(Tm));
            end
        else
            dw = g*V - a*w;
        end
        w = w + h*dw;  th = th + h*w;
        out.theta(k) = th; out.omega(k) = w; out.V(k) = V;
    end
end
