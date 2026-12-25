function out = jalankan_estimator(Ad, Bd, C, M, Pp, Rn, u, y)
%JALANKAN_ESTIMATOR Jalankan Kalman filter (gain tetap) pada data terukur.
%   u : N x 1 input efektif (V),  y : N x p pengukuran (baris = sampel)
%   C : p x 2 (eye(2) untuk [theta; omega], [1 0] untuk encoder saja)
%   Keluaran: xh (N x 2) estimasi setelah koreksi, inov (N x p) inovasi,
%   nis (N x 1) normalized innovation squared  e' S^-1 e  (rata-rata ideal = p).
    N = size(y, 1); p = size(C, 1);
    S = C * Pp * C.' + Rn; Si = inv(S);
    xh = zeros(N, 2); inov = zeros(N, p); nis = zeros(N, 1);
    x = [y(1,1); 0];                       % mulai dari posisi encoder pertama, diam
    if p == 2, x(2) = y(1,2); end
    for k = 1:N
        if k > 1
            x = Ad * x + Bd * u(k-1);       % prediksi
        end
        e = y(k,:).' - C * x;               % inovasi
        x = x + M * e;                      % koreksi
        xh(k,:) = x.'; inov(k,:) = e.'; nis(k) = e.' * Si * e;
    end
    out.xh = xh; out.inov = inov; out.nis = nis;
end
