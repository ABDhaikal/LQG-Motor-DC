function [K, S, z] = hitung_dlqr(Ad, Bd, Q, R)
%HITUNG_DLQR Gain LQR diskret: u(k) = -K x(k), meminimalkan
%   J = sum( x(k)' Q x(k) + u(k)' R u(k) ),  x(k+1) = Ad x(k) + Bd u(k).
%   Persamaan Riccati aljabar diskret (DARE):
%     S = Ad' S Ad - Ad' S Bd (Bd' S Bd + R)^-1 Bd' S Ad + Q
%     K = (Bd' S Bd + R)^-1 Bd' S Ad
%   Memakai dlqr (Control System Toolbox) bila ada; bila tidak, DARE
%   diselesaikan dengan iterasi Riccati mundur sampai konvergen.
%   z = kutub loop tertutup diskret eig(Ad - Bd K).
    if exist('dlqr', 'file') == 2 && ~exist('OCTAVE_VERSION', 'builtin')
        [K, S] = dlqr(Ad, Bd, Q, R);
    else
        S = Q;
        for it = 1:200000
            G  = (Bd.'*S*Bd + R) \ (Bd.'*S*Ad);
            Sn = Ad.'*S*Ad - Ad.'*S*Bd*G + Q;
            Sn = (Sn + Sn.')/2;
            if norm(Sn - S, 'fro') <= 1e-12 * max(1, norm(S, 'fro'))
                S = Sn; break
            end
            S = Sn;
        end
        K = (Bd.'*S*Bd + R) \ (Bd.'*S*Ad);
    end
    z = eig(Ad - Bd*K);
end
