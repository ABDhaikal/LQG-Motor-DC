%% ANALISIS UJI 4 (UJI CEPAT) - Respons step -> tau, K, dan validasi model
% Motor QNET DCMCT di NI ELVIS II+ (Dev15), data diambil 15 Des 2026.
% Alasan setiap angka (Ts, level step, lama level, dst.) dijelaskan di:
%   "4. Dokumentasi\Uji 4 - Alasan Pemilihan Angka Percobaan.pdf"
%
% Alur:
%   A. Baca data estimasi dan validasi (CSV: t [s], Vm [V], omega [rad/s], i [A])
%   B. Fit tiap step non-nol <-> non-nol dengan model orde-1 bertunda -> tau, Td, K
%   C. Peta statis omega_ss = K*Vm + c (hanya arah positif)
%   D. Validasi: simulasi model orde-1 pada U4_validasi, hitung fit % dan RMSE,
%      dibandingkan dengan model datasheet
%   E. Simpan tabel (CSV) dan grafik (PNG) ke "3. Hasil\uji cepat 15Des2026"
%
% Hanya memakai fungsi inti MATLAB (fminsearch, polyfit), tanpa toolbox.
% Jalankan dari folder ini.

clear; clc; close all;
here = fileparts(mfilename('fullpath'));
if isempty(here), here = pwd; end
addpath(fullfile(here, 'fungsi'));
dirData  = fullfile(here, '..', '2. Data mentah', 'uji cepat 15Des2026');
dirHasil = fullfile(here, '..', '3. Hasil', 'uji cepat 15Des2026');
if ~exist(dirHasil, 'dir'), mkdir(dirHasil); end

%% KONFIGURASI
% File estimasi (step +/-2 V di beberapa titik operasi)
fileEst = {'U4_step_3-5 ver1', 'U4_step_3-5', 'U4_step_2-4', 'U4_step_4-6', 'U4_step_neg2-4'};
fileVal = 'U4_validasi';     % hanya untuk validasi, TIDAK dipakai estimasi

Ts = 0.025;                  % [s] periode loop VI (40 Hz)
nRata = 40;                  % sampel di ujung tiap level untuk rata-rata tunak (1 s)

% Model datasheet (User Manual Tabel 2, b = 0): tau_ds = R*J/(Kt*Ke)
R_ds  = 8.7;                              % [ohm]
Kt_ds = 0.03334;                          % [N.m/A] = Ke [V.s/rad]
J_ds  = 1.8e-6 + 0.5*0.033*0.0242^2;      % [kg.m^2] rotor + piringan
tau_ds = R_ds*J_ds/Kt_ds^2;               % = 0.0897 s
K_ds   = 1/Kt_ds;                         % = 30.0 rad/(V.s)

% Transien awal 0 V -> level pertama dibuang selama 5*tau_ds (99,3% nilai akhir)
nBuang = ceil(5*tau_ds/Ts);               % = 18 sampel

%% A-B. FIT TIAP STEP (tau, Td, K)
% Kolom: file ke-, Va, Vb, w0, w1, tau, Td, K
hasil = [];
for k = 1:numel(fileEst)
    d = baca_U4(fullfile(dirData, [fileEst{k} '.csv']));
    t = d(:,1); v = d(:,2); w = d(:,3);

    ch = find(diff(v) ~= 0) + 1;          % indeks sampel pertama level baru
    for j = 1:numel(ch)
        c  = ch(j);
        va = v(c-1); vb = v(c);
        if va == 0 || vb == 0, continue; end   % step dari/ke 0 V kena zona mati -> dibuang

        if j < numel(ch), akhir = ch(j+1) - 1; else, akhir = numel(v); end
        if j > 1, awalSeb = ch(j-1); else, awalSeb = 1; end

        w0 = mean(w(max(c - nRata, awalSeb):c-1));      % tunak level lama
        w1 = mean(w(akhir - nRata + 1:akhir));          % tunak level baru
        [tau, Td] = fit_step_orde1(t(c:akhir) - t(c), w(c:akhir), w0, w1);
        Kstep = (w1 - w0)/(vb - va);                    % K = d(w_ss)/d(Vm) (Workbook pers. 2.2)

        hasil(end+1,:) = [k, va, vb, w0, w1, tau, Td, Kstep]; %#ok<AGROW>
    end
end

tabStep = array2table(hasil(:,2:end), ...
    'VariableNames', {'Va_V','Vb_V','w0_rad_s','w1_rad_s','tau_s','Td_s','K_rad_Vs'});
tabStep.file = fileEst(hasil(:,1)).';
tabStep = movevars(tabStep, 'file', 'Before', 1);
writetable(tabStep, fullfile(dirHasil, 'U4_hasil_tiap_step.csv'));

fprintf('Hasil per file (rata-rata +/- simpangan baku):\n');
fprintf('%-18s %4s %16s %16s\n', 'file', 'n', 'tau [ms]', 'K [rad/(V.s)]');
for k = 1:numel(fileEst)
    s = hasil(:,1) == k;
    fprintf('%-18s %4d %8.1f +/- %4.1f %8.2f +/- %4.2f\n', fileEst{k}, sum(s), ...
        1e3*mean(hasil(s,6)), 1e3*std(hasil(s,6)), mean(hasil(s,8)), std(hasil(s,8)));
end
tauNom = mean(hasil(:,6));
fprintf('Semua step (%d): tau = %.1f ms, Td = %.1f ms\n\n', ...
    size(hasil,1), 1e3*tauNom, 1e3*mean(hasil(:,7)));

%% C. PETA STATIS omega_ss = K*Vm + c (arah positif saja)
% Arah negatif dipisah karena K sisi negatif sedikit berbeda (dokumen 4.4).
Vss = []; Wss = []; sigma = [];
for k = 1:numel(fileEst)
    d = baca_U4(fullfile(dirData, [fileEst{k} '.csv']));
    v = d(:,2); w = d(:,3);
    if any(v < 0), continue; end
    batas = [1; find(diff(v) ~= 0) + 1; numel(v) + 1];
    for j = 1:numel(batas) - 1
        idx = batas(j) + nBuang : batas(j+1) - 1;       % buang transien
        if v(batas(j)) == 0 || numel(idx) < 10, continue; end
        Vss(end+1) = v(batas(j));   %#ok<AGROW>
        Wss(end+1) = mean(w(idx));  %#ok<AGROW>
        sigma(end+1) = std(w(idx)); %#ok<AGROW>
    end
end
p = polyfit(Vss, Wss, 1);
K = p(1); c = p(2);
fprintf('Peta statis: w_ss = %.3f*Vm %+.3f rad/s  (zona mati = %.2f V)\n', K, c, -c/K);
fprintf('Derau kecepatan saat tunak (simpangan baku rata-rata) = %.2f rad/s\n\n', mean(sigma));

%% D. VALIDASI PADA DATA YANG TIDAK DIPAKAI ESTIMASI
d = baca_U4(fullfile(dirData, [fileVal '.csv']));
tv = d(:,1); vv = d(:,2); y = d(:,3);

yh_gb = simulasi_orde1(vv, y(1), K,    c, tauNom, Ts);   % grey-box (data ini)
yh_ds = simulasi_orde1(vv, y(1), K_ds, 0, tau_ds, Ts);   % datasheet

% fit = 100*(1 - ||y - yhat|| / ||y - mean(y)||) [%] (sama dengan compare MATLAB)
fitPersen = @(y, yh) 100*(1 - norm(y - yh)/norm(y - mean(y)));
rmse      = @(y, yh) sqrt(mean((y - yh).^2));

fit_gb = fitPersen(y, yh_gb); rmse_gb = rmse(y, yh_gb);
fit_ds = fitPersen(y, yh_ds); rmse_ds = rmse(y, yh_ds);
fprintf('Validasi (%s):\n', fileVal);
fprintf('  grey-box : fit = %.1f %%, RMSE = %.2f rad/s\n', fit_gb, rmse_gb);
fprintf('  datasheet: fit = %.1f %%, RMSE = %.2f rad/s\n', fit_ds, rmse_ds);

ringkasan = table( ...
    {'tau_s'; 'Td_s'; 'K_peta_statis'; 'c_peta_statis'; 'fit_greybox_pct'; ...
     'RMSE_greybox'; 'fit_datasheet_pct'; 'RMSE_datasheet'}, ...
    [tauNom; mean(hasil(:,7)); K; c; fit_gb; rmse_gb; fit_ds; rmse_ds], ...
    'VariableNames', {'besaran', 'nilai'});
writetable(ringkasan, fullfile(dirHasil, 'U4_ringkasan.csv'));

%% E. GRAFIK
figure('Name', 'Validasi U4', 'Position', [100 100 900 600]);
subplot(3,1,1);
stairs(tv, vv, 'k'); grid on; ylabel('V_m [V]');
title(sprintf('Validasi %s', strrep(fileVal, '_', '\_')));
subplot(3,1,2);
plot(tv, y, 'Color', [0.6 0.6 0.6]); hold on;
plot(tv, yh_gb, 'b', tv, yh_ds, 'r--'); grid on; ylabel('\omega [rad/s]');
legend('terukur', sprintf('grey-box (fit %.1f%%)', fit_gb), ...
       sprintf('datasheet (fit %.1f%%)', fit_ds), 'Location', 'best');
subplot(3,1,3);
plot(tv, y - yh_gb, 'b'); grid on; ylabel('residu [rad/s]'); xlabel('t [s]');
saveas(gcf, fullfile(dirHasil, 'U4_validasi_model.png'));

figure('Name', 'Peta statis U4');
plot(Vss, Wss, 'o'); hold on;
vg = linspace(min(Vss), max(Vss), 10);
plot(vg, polyval(p, vg), 'r'); grid on;
xlabel('V_m [V]'); ylabel('\omega_{ss} [rad/s]');
title(sprintf('\\omega_{ss} = %.2f V_m %+.2f', K, c));
saveas(gcf, fullfile(dirHasil, 'U4_peta_statis.png'));

fprintf('\nHasil disimpan di: %s\n', dirHasil);
