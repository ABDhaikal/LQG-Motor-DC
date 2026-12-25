function [t, u, y, m] = siapkan_prbs(file, p, kappa)
%SIAPKAN_PRBS Sama dengan fungsi lokal "siapkan" di penyusunan_kalman.m (tahap 5):
%   offset tacho dibuang, encoder dibagi kappa, input efektif (Coulomb), topeng bagian PRBS.
    d = baca_data(file);
    t = d(:,1); V = d(:,2);
    i0 = find(abs(V) > 0, 1);
    off = mean(d(1:max(i0-1,1), 4));
    w = d(:,4) - off;
    th = (d(:,5) - d(1,5)) / kappa;
    u = input_efektif(V, w, p.Tc, p.R, p.Kt);
    y = [th, w];
    m = t > 1.3 & t < t(find(abs(V) > 0, 1, 'last'));
end
