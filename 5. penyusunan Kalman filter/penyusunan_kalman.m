%% 5. PENYUSUNAN KALMAN FILTER DAN LQG - kendali posisi motor DC QNET
% Langkah:
%   1. Ambil A, B (tahap 3) dan K, Ts (tahap 4); diskretisasi ZOH Ts = 5 ms
%   2. Kovarians noise pengukuran Rn:
%        encoder : kuantisasi (2*pi/N)^2/12, N = 1440
%        tacho   : var(omega) data Uji 1 (rotor ditahan -> omega sejati = 0)
%   3. Kovarians noise proses Qn awal dari residu model pada data PRBS estimasi,
%      noise dianggap masuk lewat input (G = B, satuan V^2)
%   4. Gain Kalman (Riccati diskret), cek kutub estimator terhadap kutub LQR
%   5. Penalaan Qn offline pada data PRBS validasi (salinan terkoreksi N1440):
%        kriteria utama: estimator yang HANYA memakai encoder harus bisa
%        merekonstruksi omega tacho (validasi silang); NIS sebagai diagnosis
%   6. LQG = Kalman + K tahap 4, simulasi plant nonlinier dengan noise sensor
% Model y = [theta_encoder; omega_tacho] = C x, C = eye(2).

clear; clc; close all;
here = fileparts(mfilename('fullpath'));
if isempty(here), here = pwd; end
addpath(fullfile(here, 'fungsi'));
addpath(fullfile(here, '..', '3. penyusunan state space', 'fungsi'));   % baca_data, input_efektif, fit_persen
addpath(fullfile(here, '..', '4. penyusunan LQR', 'fungsi'));           % simulasi_posisi, kinerja
dirData  = fullfile(here, '..', '2. Identifikasi parameter (4 pengujian)');
dirHasil = fullfile(here, 'hasil');
if ~exist(dirHasil, 'dir'), mkdir(dirHasil); end
if exist(fullfile(dirHasil, 'log_penyusunan_kalman.txt'), 'file')
    delete(fullfile(dirHasil, 'log_penyusunan_kalman.txt'));
end
diary(fullfile(dirHasil, 'log_penyusunan_kalman.txt')); diary on;

%% 1. MODEL DAN GAIN LQR
M3 = load(fullfile(here, '..', '3. penyusunan state space', 'hasil', 'model_state_space.mat'));
M4 = load(fullfile(here, '..', '4. penyusunan LQR', 'hasil', 'gain_lqr.mat'));
A = M3.A; B = M3.B; K = M4.K; Ts = M4.Ts; Vmax = M4.Vmax; r = M4.r; p = M4.p;
Vc = p.Tc*p.R/p.Kt;                      % offset tegangan setara gesekan Coulomb
Nenc = 1440; q = 2*pi/Nenc;
C = eye(2);
[Ad, Bd] = diskretisasi(A, B, Ts);
Gd = Bd;                                 % noise proses masuk lewat input (G = B)
fprintf('Model tahap 3: A = %s, B = %s\n', mat2str(A, 5), mat2str(B, 5));
fprintf('Gain LQR tahap 4: K = %s, Ts = %g s\n', mat2str(K, 5), Ts);
fprintf('Diskret ZOH: Ad = %s, Bd = %s\n', mat2str(Ad, 6), mat2str(Bd, 6));
Ob = [C; C*Ad];
fprintf('Keteramatan [C; C*Ad]: rank = %d (encoder saja: rank %d)\n\n', rank(Ob), rank([1 0; [1 0]*Ad]));

%% 2. NOISE PENGUKURAN Rn
Renc = q^2/12;
f1 = dir(fullfile(dirData, 'Pengujian 1', '2. Data mentah', 'Uji1_R_*.txt'));
varT = zeros(numel(f1), 1); meanT = varT; nT = varT;
for k = 1:numel(f1)
    d = baca_data(fullfile(f1(k).folder, f1(k).name));
    varT(k) = var(d(:,4)); meanT(k) = mean(d(:,4)); nT(k) = size(d,1);
end
Rt = sum((nT-1).*varT) / sum(nT-1);      % varians gabungan (pooled)
Rn = diag([Renc, Rt]);
fprintf('Rn encoder (kuantisasi, N = %d): %.3e rad^2 (std %.4f rad = %.3f derajat)\n', Nenc, Renc, sqrt(Renc), sqrt(Renc)*180/pi);
fprintf('Rn tacho (Uji 1, %d file, rotor ditahan): %.4f (rad/s)^2 (std %.3f rad/s), offset rata-rata %.3f rad/s\n', ...
    numel(f1), Rt, sqrt(Rt), mean(meanT));
tabTacho = table(string({f1.name}).', nT, meanT, sqrt(varT), 'VariableNames', {'file','n','mean_rad_s','std_rad_s'});

%% 3. Qn AWAL DARI RESIDU MODEL (PRBS ESTIMASI)
dirPRBS = fullfile(dirData, 'Pengujian 5 (PRBS)', '2. Data mentah', 'terkoreksi N1440');
fP = dir(fullfile(dirPRBS, 'uji5_prbs_*.txt'));
fP = fullfile(dirPRBS, sort({fP.name}));
iEst = find(contains(fP, 'estimasi'));
iVal = setdiff(1:numel(fP), iEst);

% Konsistensi skala encoder vs tacho: sudut encoder dibanding integral omega tacho.
% Model tahap 3 diidentifikasi dari tacho, jadi encoder diskalakan ke satuan tacho:
% theta_model = theta_enc / kappa  (setara N_efektif = N * kappa).
kap = zeros(numel(fP), 1);
for j = 1:numel(fP)
    [t, ~, y] = siapkan(fP{j}, p, 1);
    kap(j) = (y(end,1) - y(1,1)) / trapz(t, y(:,2));
end
kappa = kap(iEst);
fprintf('Rasio sudut encoder (N = %d) / integral omega tacho per file PRBS: %s\n', Nenc, mat2str(kap.', 4));
fprintf('kappa (file estimasi) = %.4f -> N efektif = %.0f pulsa/putaran\n', kappa, Nenc*kappa);
fprintf('PERHATIAN: encoder dan tacho tidak konsisten %.1f %%. Encoder dibagi kappa agar cocok dengan model.\n', (kappa-1)*100);
[t, u, y, m] = siapkan(fP{iEst}, p, kappa);
w = y(:,2);

% Noise encoder efektif dari data. Kecepatan dari selisih encoder jauh lebih bising
% daripada kuantisasi karena loop LabVIEW on-demand tidak tepat 5 ms (jitter waktu
% sampling; t di file = indeks * 5 ms). Dari e = dtheta - Ts*(w(k)+w(k-1))/2:
%   var(e) = 2*Rth + Ts^2*Rt/2   ->   Rth = (var(e) - Ts^2*Rt/2)/2
eTh = diff(y(:,1)) - Ts*(w(2:end) + w(1:end-1))/2;
eTh = eTh(m(2:end));
RencQ = Renc;
Renc = max(RencQ, (var(eTh) - Ts^2*Rt/2)/2);
RnData   = diag([Renc, Rt]);      % noise efektif saat berputar cepat (data PRBS)
RnDesain = diag([RencQ, Rt]);     % noise saat posisi diam di setpoint (jitter x omega ~ 0)
Rn = RnDesain;
fprintf('Noise encoder efektif dari data PRBS: %.3e rad^2 (std %.4f rad = %.2f derajat), %.0fx varians kuantisasi\n', ...
    Renc, sqrt(Renc), sqrt(Renc)*180/pi, Renc/RencQ);
fprintf('   -> setara noise kecepatan dari encoder ~%.1f rad/s: jitter waktu loop, bukan resolusi encoder.\n', sqrt(2*Renc)/Ts);
sigT = sqrt(Renc) / sqrt(mean(w(m).^2));   % std jitter waktu setara (s): galat theta = omega * dt
fprintf('   Galat jitter sebanding omega (std jitter waktu setara %.2f ms pada omega rms %.0f rad/s),\n', sigT*1e3, sqrt(mean(w(m).^2)));
fprintf('   jadi di sekitar setpoint (omega ~ 0) tinggal kuantisasi.\n');
fprintf('   Desain Kalman memakai Rn encoder = kuantisasi; Rn data dipakai untuk uji offline (validasi silang, NIS).\n');
dist = (w(2:end) - Ad(2,2)*w(1:end-1) - Bd(2)*u(1:end-1)) / Bd(2);   % gangguan input setara (V)
dist = dist(m(1:end-1));
Qn0 = var(dist) - (1 + Ad(2,2)^2) * Rt / Bd(2)^2;                    % kurangi kontribusi noise tacho
Qn0 = max(Qn0, 1e-4);
fprintf('\nResidu model PRBS estimasi: var(d) = %.4f V^2, kontribusi noise tacho %.4f V^2\n', ...
    var(dist), (1 + Ad(2,2)^2) * Rt / Bd(2)^2);
fprintf('Qn awal = %.4f V^2 (std gangguan input %.3f V)\n', Qn0, sqrt(Qn0));

%% 4. GAIN KALMAN AWAL
[M0, L0, P0, Pp0] = hitung_kalman_d(Ad, Gd, C, Qn0, Rn);
laporkan_kutub('Kalman (Qn awal)', Ad, M0, C, Ts, A, B, K);
if exist('kalman', 'file') == 2
    [~, Lk, ~, Mk] = kalman(ss(Ad, [Bd Gd], C, zeros(2,2), Ts), Qn0, Rn);
    fprintf('Cek dengan kalman(): selisih maks M = %.2e, L = %.2e\n', max(abs(Mk(:)-M0(:))), max(abs(Lk(:)-L0(:))));
end

%% 5. PENALAAN Qn PADA DATA PRBS VALIDASI
alfa = logspace(-3, 3, 25);
fitEnc = zeros(numel(alfa), numel(iVal)); nisAll = fitEnc; rmsTh = fitEnc; rasio = zeros(numel(alfa), 1);
plqr = max(abs(real(eig(A - B*K))));
val = cell(numel(iVal), 1);
for j = 1:numel(iVal)
    [t, u, y, m] = siapkan(fP{iVal(j)}, p, kappa);
    val{j} = struct('t', t, 'u', u, 'y', y, 'm', m);
end
for a = 1:numel(alfa)
    Qn = alfa(a) * Qn0;
    Md = hitung_kalman_d(Ad, Gd, C, Qn, RnDesain);
    rasio(a) = min(abs(real(log(eig((eye(2) - Md*C)*Ad))/Ts))) / plqr;
    [Mb, ~, ~, Ppb] = hitung_kalman_d(Ad, Gd, C, Qn, RnData);
    [Me, ~, ~, Ppe] = hitung_kalman_d(Ad, Gd, [1 0], Qn, Renc);
    for j = 1:numel(iVal)
        v = val{j};
        ob = jalankan_estimator(Ad, Bd, C, Mb, Ppb, RnData, v.u, v.y);
        oe = jalankan_estimator(Ad, Bd, [1 0], Me, Ppe, Renc, v.u, v.y(:,1));
        nisAll(a,j) = mean(ob.nis(v.m));
        fitEnc(a,j) = fit_persen(v.y(v.m,2), oe.xh(v.m,2));
        rmsTh(a,j) = sqrt(mean((oe.xh(v.m,1) - v.y(v.m,1)).^2));
    end
end
tabTala = table(alfa.', alfa.'*Qn0, mean(fitEnc,2), min(fitEnc,[],2), mean(nisAll,2), mean(rmsTh,2), rasio, ...
    'VariableNames', {'alfa','Qn_V2','fit_omega_encoder_saja_rata','fit_omega_min','NIS_rata_2sensor','rms_theta_rad','rasio_kutub_est_per_LQR'});
disp('Penalaan Qn = alfa * Qn_awal (data PRBS validasi):'); disp(tabTala);
[~, aData] = max(mean(fitEnc, 2));
Mdat = hitung_kalman_d(Ad, Gd, C, alfa(aData)*Qn0, RnData);
rDat = min(abs(real(log(eig((eye(2) - Mdat*C)*Ad))/Ts))) / plqr;
fprintf('Optimum data murni (Rn data): alfa = %.3g (fit %.1f %%), estimator hanya %.2fx kecepatan LQR -> terlalu lambat untuk LQG.\n', ...
    alfa(aData), mean(fitEnc(aData,:)), rDat);
% Syarat: estimator 2-5x lebih cepat dari LQR; di dalamnya pilih fit validasi silang terbaik
ok = find(rasio >= 2 & rasio <= 5);
if isempty(ok), [~, ok] = min(abs(rasio - 3)); end
[~, j] = max(mean(fitEnc(ok,:), 2)); aBest = ok(j);
Qn = alfa(aBest) * Qn0;
fprintf('Dipilih alfa = %.3g -> Qn = %.4f V^2 (std %.3f V): estimator %.2fx LQR, fit omega (encoder saja) %.1f %%\n', ...
    alfa(aBest), Qn, sqrt(Qn), rasio(aBest), mean(fitEnc(aBest,:)));
fprintf('NIS rata-rata (2 sensor) = %.2f (ideal 2; >2 berarti galat model masih lebih besar dari noise)\n\n', mean(nisAll(aBest,:)));

[Mk, Lk, Pk, Ppk] = hitung_kalman_d(Ad, Gd, C, Qn, Rn);
[zEst, sEst] = laporkan_kutub('Kalman terpilih', Ad, Mk, C, Ts, A, B, K);
fprintf('Gain Kalman bentuk current M =\n'); disp(Mk);
fprintf('Std galat estimasi tunak: theta %.4f rad, omega %.3f rad/s\n\n', sqrt(Pk(1,1)), sqrt(Pk(2,2)));

% hasil estimator pada semua file PRBS dengan Qn terpilih
fprintf('%-50s %10s %10s %12s %12s\n', 'file PRBS (N1440)', 'fitW_enc', 'fitW_2s', 'std(w-wh)', 'NIS');
[Me, ~, ~, Ppe] = hitung_kalman_d(Ad, Gd, [1 0], Qn, Renc);
tabEst = {};
for j = 1:numel(fP)
    [t, u, y, m] = siapkan(fP{j}, p, kappa);
    ob = jalankan_estimator(Ad, Bd, C, Mk, Ppk, RnData, u, y);
    oe = jalankan_estimator(Ad, Bd, [1 0], Me, Ppe, Renc, u, y(:,1));
    [~, nm] = fileparts(fP{j});
    r1 = fit_persen(y(m,2), oe.xh(m,2)); r2 = fit_persen(y(m,2), ob.xh(m,2));
    r3 = std(y(m,2) - ob.xh(m,2)); r4 = mean(ob.nis(m));
    fprintf('%-50s %9.1f%% %9.1f%% %12.3f %12.2f\n', nm, r1, r2, r3, r4);
    tabEst(end+1,:) = {nm, r1, r2, r3, r4}; %#ok<SAGROW>
    if j == iVal(1)
        gEst = struct('t', t, 'y', y, 'ob', ob, 'oe', oe, 'nm', nm);
    end
end
tabEst = cell2table(tabEst, 'VariableNames', {'file','fit_omega_encoder_saja','fit_omega_2sensor','std_omega_tacho_min_estimasi','NIS'});

%% 6. SIMULASI LQG (PLANT NONLINIER + NOISE SENSOR)
Tsim = 2;
s = struct('Ad', Ad, 'Bd', Bd, 'M', Mk, 'Rt', Rt, 'sigT', sigT, 'Nenc', Nenc, 'Vc', Vc, 'seed', 1);
sIdeal = simulasi_posisi(K, 0, p, r, Tsim, Ts, Vmax, true);
skn = {'mentah', 'ideal', 'Umpan balik langsung (tanpa filter), encoder ideal'; ...
       'lqg',    'ideal', 'LQG, encoder berarah ideal (kuadratur)'; ...
       'lqg',    'estimasi', 'LQG, encoder jalur A, arah dari omega estimasi'; ...
       'lqg',    'tacho',    'LQG, encoder jalur A, arah dari tacho'; ...
       'mentah', 'tacho',    'Tanpa filter, encoder jalur A, arah dari tacho'};
hs = cell(size(skn,1), 1);
mI = kinerja(sIdeal.t, sIdeal.theta, r, sIdeal.V);
akhir = sIdeal.t > Tsim - 0.5;
tabSim = {'LQR, state sejati (tahap 4)', mI.OS, mI.tr, mI.ts, mI.ess, mI.umax, std(sIdeal.V(akhir)), 0};
fprintf('%-52s %7s %7s %7s %9s %7s %9s %10s\n', 'skenario (step 90 derajat)', 'OS%', 'tr', 'ts', 'ess', 'umax', 'stdV_akhir', 'rms_eTh');
fprintf('%-52s %7.2f %7.3f %7.3f %9.4f %7.2f %9.3f %10s\n', tabSim{1,1:7}, '-');
for k = 1:size(skn,1)
    s.mode = skn{k,1}; s.arah = skn{k,2};
    hs{k} = simulasi_lqg(K, p, r, Tsim, Ts, Vmax, s);
    mk = kinerja(hs{k}.t, hs{k}.theta, r, hs{k}.V);
    if strcmp(s.mode, 'lqg'), eTh = hs{k}.thHat - hs{k}.theta; else, eTh = hs{k}.thEnc - hs{k}.theta; end
    row = {skn{k,3}, mk.OS, mk.tr, mk.ts, mk.ess, mk.umax, std(hs{k}.V(akhir)), sqrt(mean(eTh.^2))};
    tabSim(end+1,:) = row; %#ok<SAGROW>
    fprintf('%-52s %7.2f %7.3f %7.3f %9.4f %7.2f %9.3f %10.4f\n', row{:});
end
tabSim = cell2table(tabSim, 'VariableNames', {'skenario','OS_persen','tr_s','ts_s','ess_rad','umax_V','std_V_0p5s_akhir','rms_galat_theta_rad'});

%% GRAFIK
figure('Name', 'Penalaan Qn', 'Position', [40 40 900 600]);
subplot(2,1,1); semilogx(alfa*Qn0, fitEnc, '-o', 'MarkerSize', 3); hold on;
semilogx(alfa*Qn0, mean(fitEnc,2), 'k', 'LineWidth', 2); xline(Qn, 'r--');
grid on; ylabel('fit \omega (%)'); yyaxis right; semilogx(alfa*Qn0, rasio, 'm-s', 'MarkerSize', 3); ylabel('kutub estimator / LQR'); yyaxis left; title('Validasi silang: estimator encoder saja vs \omega tacho (tiap file validasi, hitam = rata-rata)');
subplot(2,1,2); loglog(alfa*Qn0, mean(nisAll,2), 'k-o', 'MarkerSize', 3); hold on; yline(2, 'b--'); xline(Qn, 'r--');
grid on; xlabel('Q_n (V^2)'); ylabel('NIS rata-rata'); title('NIS estimator 2 sensor (ideal = 2)');
saveas(gcf, fullfile(dirHasil, 'grafik_penalaan_Qn.png'));

figure('Name', 'Estimasi PRBS', 'Position', [60 40 1000 650]);
jd = gEst.t > 5 & gEst.t < 7;
subplot(2,1,1);
plot(gEst.t(jd), gEst.y(jd,1), '.', 'Color', [0.6 0.6 0.6]); hold on; plot(gEst.t(jd), gEst.ob.xh(jd,1), 'r');
grid on; ylabel('\theta (rad)'); legend('encoder (N1440 / \kappa)', 'estimasi Kalman', 'Location', 'northwest');
title(sprintf('%s (validasi), potongan 5-7 s', strrep(gEst.nm, '_', '\_')));
subplot(2,1,2);
plot(gEst.t(jd), gEst.y(jd,2), 'Color', [0.6 0.6 0.6]); hold on;
plot(gEst.t(jd), gEst.ob.xh(jd,2), 'r'); plot(gEst.t(jd), gEst.oe.xh(jd,2), 'b--');
grid on; ylabel('\omega (rad/s)'); xlabel('t (s)');
legend('tacho', 'Kalman 2 sensor', 'Kalman encoder saja (tacho tidak dipakai)', 'Location', 'southeast');
saveas(gcf, fullfile(dirHasil, 'grafik_estimasi_prbs_validasi.png'));

figure('Name', 'Simulasi LQG', 'Position', [80 30 1000 800]);
warna = lines(size(skn,1));
subplot(3,1,1); plot(sIdeal.t, sIdeal.theta*180/pi, 'k', 'LineWidth', 1.5); hold on;
for k = 1:size(skn,1), plot(hs{k}.t, hs{k}.theta*180/pi, 'Color', warna(k,:)); end
yline(r*180/pi, 'k:'); grid on; ylabel('\theta (derajat)');
legend(['LQR state sejati'; skn(:,3)], 'Location', 'southeast', 'FontSize', 7);
title('Step posisi 90° pada plant nonlinier (gesekan Coulomb, saturasi 10 V, noise tacho, noise + kuantisasi encoder)');
subplot(3,1,2); plot(sIdeal.t, sIdeal.V, 'k', 'LineWidth', 1.5); hold on;
for k = 1:size(skn,1), plot(hs{k}.t, hs{k}.V, 'Color', warna(k,:)); end
grid on; ylabel('V_m (V)'); ylim([-Vmax-1 Vmax+1]);
subplot(3,1,3); plot(hs{2}.t, hs{2}.wTach, 'Color', [0.7 0.7 0.7]); hold on;
plot(hs{2}.t, hs{2}.omega, 'k'); plot(hs{2}.t, hs{2}.wHat, 'r');
grid on; ylabel('\omega (rad/s)'); xlabel('t (s)'); legend('tacho bernoise', '\omega sejati', '\omega estimasi (LQG, encoder berarah)');
saveas(gcf, fullfile(dirHasil, 'grafik_simulasi_lqg.png'));

%% SIMPAN
writetable(tabTacho, fullfile(dirHasil, 'noise_tacho_uji1.csv'));
writetable(tabTala, fullfile(dirHasil, 'penalaan_Qn.csv'));
writetable(tabEst, fullfile(dirHasil, 'estimasi_prbs.csv'));
writetable(tabSim, fullfile(dirHasil, 'simulasi_lqg.csv'));
M = Mk; L = Lk; P = Pk; Pp = Ppk;
save(fullfile(dirHasil, 'kalman_lqg.mat'), 'Ad', 'Bd', 'Gd', 'C', 'M', 'L', 'P', 'Pp', 'Qn', 'Qn0', 'Rn', ...
    'Renc', 'RencQ', 'sigT', 'RnData', 'RnDesain', 'Rt', 'kappa', 'K', 'Ts', 'Vmax', 'Vc', 'Nenc', 'zEst', 'sEst', 'alfa', 'A', 'B', 'p');
fprintf('\nPersamaan estimator untuk LabVIEW (tiap Ts = %g s):\n', Ts);
fprintf('  ukur     : th_enc = pulsa*2*pi/%d/%.4f (encoder diskalakan ke tacho), w_tach = tacho - offset diam\n', Nenc, kappa);
fprintf('  prediksi : th_p = %.6f*th + %.6f*w + %.6f*u_prev\n', Ad(1,1), Ad(1,2), Bd(1));
fprintf('             w_p  = %.6f*w + %.6f*u_prev\n', Ad(2,2), Bd(2));
fprintf('  koreksi  : th = th_p + %.6f*(th_enc - th_p) + %.6f*(w_tach - w_p)\n', Mk(1,1), Mk(1,2));
fprintf('             w  = w_p  + %.6f*(th_enc - th_p) + %.6f*(w_tach - w_p)\n', Mk(2,1), Mk(2,2));
fprintf('  kendali  : V = -(%.4f*(th - r) + %.4f*w), saturasi +/-%g V\n', K(1), K(2), Vmax);
fprintf('  u_prev   = V - %.3f*sign(w)*(|w| > 5)   (kompensasi Coulomb di model estimator)\n', Vc);
fprintf('\nHasil tersimpan di folder: %s\n', dirHasil);
diary off;

%% ------------------------------------------------------------------------
function [t, u, y, m] = siapkan(file, p, kappa)
% Baca data PRBS terkoreksi N1440, buang offset tacho (rata-rata saat Vm = 0 di awal),
% skala encoder dibagi kappa, input efektif dengan kompensasi Coulomb, topeng bagian PRBS.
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

function [z, sc] = laporkan_kutub(judul, Ad, M, C, Ts, A, B, K)
% Kutub galat estimator (bentuk current: eig((I - M C) Ad)) dan ekuivalen kontinunya.
    z = eig((eye(2) - M*C) * Ad);
    sc = log(z) / Ts;
    pl = eig(A - B*K);
    fprintf('%s: kutub estimator diskret %s -> kontinu %s rad/s\n', judul, mat2str(z.', 4), mat2str(sc.', 4));
    fprintf('   kutub LQR %s rad/s -> estimator %.1fx lebih cepat dari LQR (aturan praktis 2-5x)\n', ...
        mat2str(pl.', 4), min(abs(real(sc))) / max(abs(real(pl))));
end
