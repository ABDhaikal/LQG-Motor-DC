function [tau, Td] = fit_step_orde1(tt, w, w0, w1)
%FIT_STEP_ORDE1 Mencocokkan satu step dengan respons orde-1 bertunda.
%   Model (step tidak harus dimulai dari nol, lihat koreksi Workbook pers. 2.3):
%       w(t) = w0 + (w1 - w0)*(1 - exp(-(t - Td)/tau)),  t >= Td
%       w(t) = w0,                                        t <  Td
%   tt : waktu relatif terhadap saat step (s), w : kecepatan terukur (rad/s)
%   w0, w1 : nilai tunak sebelum dan sesudah step (dihitung di luar fungsi)
%   Keluaran: tau (s) dan waktu mati efektif Td (s), via fminsearch.

    model = @(p) w0 + (w1 - w0) .* (tt >= p(2)) ...
                 .* (1 - exp(-(tt - p(2)) ./ max(p(1), 1e-4)));
    biaya = @(p) sum((w - model(p)).^2);
    p = fminsearch(biaya, [0.1, 0.01], optimset('Display', 'off', 'MaxFunEvals', 4000));
    tau = p(1);
    Td  = max(p(2), 0);
end
