function [M, L, P, Pp] = hitung_kalman_d(Ad, Gd, C, Qn, Rn)
%HITUNG_KALMAN_D Kalman filter diskret keadaan tunak.
%   Model: x(k+1) = Ad x(k) + Bd u(k) + Gd w(k),  y(k) = C x(k) + v(k)
%          E[w w'] = Qn,  E[v v'] = Rn
%   Keluaran:
%     M  : gain bentuk "current" (filter):  xh(k|k) = xh(k|k-1) + M (y(k) - C xh(k|k-1))
%     L  : gain bentuk prediktor = Ad*M (sama dengan L dari kalman/dlqe)
%     P  : kovarians galat setelah koreksi, Pp : kovarians galat prediksi
%   Riccati diskret diselesaikan dengan iterasi sampai konvergen (tanpa toolbox).
    Q = Gd * Qn * Gd.';
    Pp = Q + eye(size(Ad)) * 1e-6;
    for it = 1:200000
        S  = C * Pp * C.' + Rn;
        M  = Pp * C.' / S;
        P  = (eye(size(Ad)) - M * C) * Pp;
        Pn = Ad * P * Ad.' + Q;
        if norm(Pn - Pp, 'fro') <= 1e-13 * max(1, norm(Pp, 'fro'))
            Pp = Pn; break
        end
        Pp = Pn;
    end
    S = C * Pp * C.' + Rn;
    M = Pp * C.' / S;
    P = (eye(size(Ad)) - M * C) * Pp;
    P = (P + P.')/2;
    L = Ad * M;
end
