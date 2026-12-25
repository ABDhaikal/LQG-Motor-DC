%% Banding uji gangguan (piringan digeser tangan) untuk tiga skema kendali posisi.
%  Sumber metrik:
%   LQG tanpa integrator (ulang 19-12): 3. Hasil/uji6_2026-12-19_run2_gangguan_metrik.csv (olah_gangguan_umum.m, ambang = 8;
%                                  run 18-12 setpoint 90 saja tetap di uji6_2026-12-18_run2_gangguan_metrik.csv)
%   LQG + integrator (19-12)     : 3. Hasil/uji6A_2026-12-19_run2_gangguan_metrik.csv (olah_gangguan_umum.m,
%                                  evBuang = 7 [ekor step 90->0], evGabung = [8 9])
%   LQR tanpa Kalman (19-12)     : 3. Hasil/uji6B_2026-12-19_run2_gangguan_metrik.csv (olah_gangguan_umum.m)
%  pulih 1 derajat = dari rilis sampai theta tetap dalam +-1 derajat dari posisi diam akhirnya (definisi sama).
%  Output: 3. Hasil/banding_tiga_skema_gangguan_2026-12-19.csv
here = fileparts(mfilename('fullpath')); if isempty(here), here = pwd; end
h = fullfile(here, '3. Hasil');
L = readtable(fullfile(h, 'uji6_2026-12-19_run2_gangguan_metrik.csv'));
A = readtable(fullfile(h, 'uji6A_2026-12-19_run2_gangguan_metrik.csv'));
B = readtable(fullfile(h, 'uji6B_2026-12-19_run2_gangguan_metrik.csv'));
rentang = @(x) sprintf('%.2f-%.2f', min(x), max(x));
rentang1 = @(x) sprintf('%.1f-%.1f (rata %.1f)', min(x), max(x), mean(x));
S = table();
S.skema = {'LQG tanpa integrator (19-12)'; 'LQG + integrator (19-12)'; 'LQR tanpa Kalman (19-12)'};
S.setpoint_deg = {'30, 90, 0'; '0, 30, 90, 0'; '30, 90, 0'};
S.jumlah_gangguan = [height(L); height(A); height(B)];
S.simpangan_abs_deg = {rentang1(abs(L.simpangan_maks_deg)); rentang1(abs(A.simpangan_maks_deg)); rentang1(abs(B.simpangan_maks_deg))};
S.pulih_5deg_s = {rentang(L.pulih_5deg_s(~isnan(L.pulih_5deg_s))); rentang(A.pulih_5deg_s); rentang(B.pulih_5deg_s)};
S.pulih_1deg_s = {rentang(L.pulih_1deg_s); rentang(A.pulih_1deg_s(~isnan(A.pulih_1deg_s))); rentang(B.pulih_1deg_s(~isnan(B.pulih_1deg_s)))};
S.galat_sisa_abs_deg = {rentang1(abs(L.galat_sisa_deg)); rentang1(abs(A.galat_sisa_deg)); rentang1(abs(B.galat_sisa_deg))};
S.Vm_diam_abs_V = {rentang(abs(L.Vm_diam_V)); rentang(abs(A.Vm_diam_V)); rentang(abs(B.Vm_diam_V))};
rentang3 = @(x) sprintf('%.3f-%.3f', min(x), max(x));
S.std_Vm_diam_V = {rentang3(L.std_Vm_diam_V); rentang3(A.std_Vm_diam_V); rentang3(B.std_Vm_diam_V)};
disp(S);
writetable(S, fullfile(h, 'banding_tiga_skema_gangguan_2026-12-19.csv'));
