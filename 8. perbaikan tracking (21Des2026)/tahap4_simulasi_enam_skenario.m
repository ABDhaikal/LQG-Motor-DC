%% TAHAP 4 - SIMULASI 6 SKENARIO SEBELUM UJI ALAT (perbaikan 21-12-2026)
% 3 skema x 2 kondisi, semuanya memakai hukum kendali tracking Stengel V = CF*r - CB*x - CI*z:
%   LQR              : x = [theta encoder; omega tacho] langsung           (VI Uji6B baru)
%   LQG              : x = estimasi Kalman tahap 3                           (VI Uji6 baru)
%   LQG + integrator : x = estimasi Kalman + z, PI LQ tahap 2                (VI Uji6A baru)
% Tanpa gangguan : setpoint 0 -> 30 -> 90 -> 0 derajat, 4 s per step.
% Dengan gangguan: setpoint 90 derajat, gangguan tegangan setara +3 V (1 s) lalu -3 V (1 s),
%                  sama untuk ketiga skema (di alat: kontrol "Gangguan (V)" di VI, lihat tahap 5).
% Model sensor seperti VI (encoder jalur A, arah dari tacho, jitter, noise tacho Uji 1).
% Dua plant: gesekan statis = Coulomb (0,47 V, model identifikasi) dan ambang 1 V (lebih berat).
% Pembanding: desain lama (K kontinu [20 0,3578]; integrator Ki 20) pada profil tanpa gangguan.

clear; clc; close all;
here = fileparts(mfilename('fullpath')); if isempty(here), here = pwd; end
addpath(fullfile(here, 'fungsi'));
dirHasil = fullfile(here, 'hasil');
fLog = fullfile(dirHasil, 'log_tahap4_simulasi.txt'); if exist(fLog, 'file'), delete(fLog); end
diary(fLog); diary on;
T1 = load(fullfile(dirHasil, 'tahap1_lqr_diskret.mat'));
T2 = load(fullfile(dirHasil, 'tahap2_tracking_stengel.mat'));
T3 = load(fullfile(dirHasil, 'tahap3_kalman.mat'));
M5 = load(fullfile(here, '..', '5. penyusunan Kalman filter', 'hasil', 'kalman_lqg.mat'));
p = T1.p; Ts = T1.Ts;
s0 = struct('Ts', Ts, 'Vmax', T1.Vmax, 'Nenc', 1440, 'Rt', M5.Rt, 'sigT', M5.sigT, 'Vc', T1.Vc, ...
            'Ad', T3.Ad, 'Bd', T3.Bd, 'M', T3.M, 'seed', 1);
gLQR = struct('CB', T1.K, 'CF', T1.CF, 'CI', 0);
gPI  = struct('CB', T2.CP, 'CF', T2.CFi, 'CI', T2.CI, 'wBand', T2.wBand);
skema = {'LQR', 'lqr', gLQR; 'LQG', 'lqg', gLQR; 'LQG + integrator', 'lqg', gPI};
% desain lama (pembanding)
sLama = s0; sLama.M = M5.M;
gLama  = struct('CB', [20 0.3578], 'CF', 20, 'CI', 0);
gLamaI = struct('CB', [20.3879 0.3612], 'CF', 20.3879, 'CI', 20);
lama = {'LQR lama (kontinu)', 'lqr', gLama; 'LQG lama', 'lqg', gLama; 'LQG + integrator lama', 'lqg', gLamaI};

rStep = @(t) (t >= 0.5)*30*pi/180 + (t >= 4.5)*60*pi/180 - (t >= 8.5)*90*pi/180; tStep = [0.5 4.5 8.5]; TsimS = 12.5;
r90 = pi/2; rG = @(t) r90*(t >= 0.5);
dG = @(t) 3*(t >= 3 & t < 4) - 3*(t >= 6 & t < 7); tMulai = [3 6]; tLepas = [4 7]; tAkhir = [6 9.45]; TsimG = 9.5;
Vstat = [T1.Vc, 1.0];
rows = {}; simpan = struct();
for v = 1:numel(Vstat)
    fprintf('\n===== Ambang gesekan statis %.2f V =====\n', Vstat(v));
    fprintf('TANPA GANGGUAN (0->30->90->0):\n%-24s %-18s %-18s %-22s %-18s\n', 'skema', 'OS (%)', 'pita 1 deg (s)', 'galat akhir (deg)', 'std Vm diam (V)');
    daftar = [skema; lama];
    for k = 1:size(daftar,1)
        s = s0; if k > 3, s = sLama; end
        s.mode = daftar{k,2}; s.Vstat = Vstat(v);
        o = simulasi_tracking(daftar{k,3}, p, rStep, @(t) 0, TsimS, s);
        [OS, t1, gA, sV] = metrik_profil(o, tStep, TsimS);
        fprintf('%-24s %-18s %-18s %-22s %-18s\n', daftar{k,1}, mat2str(OS,3), mat2str(t1,3), mat2str(gA,3), mat2str(sV,2));
        rows(end+1,:) = {sprintf('%.2f', Vstat(v)), daftar{k,1}, 'tanpa', max(OS), max(t1), max(abs(gA)), max(sV), NaN, NaN}; %#ok<SAGROW>
        if k <= 3, simpan.(sprintf('S%d_v%d', k, v)) = o; end
    end
    fprintf('DENGAN GANGGUAN (setpoint 90, +3 V lalu -3 V selama 1 s):\n%-24s %-18s %-18s %-22s %-18s\n', 'skema', 'simpangan (deg)', 'pulih 1 deg (s)', 'galat akhir (deg)', 'std Vm diam (V)');
    for k = 1:3
        s = s0; s.mode = skema{k,2}; s.Vstat = Vstat(v);
        o = simulasi_tracking(skema{k,3}, p, rG, dG, TsimG, s);
        [dev, tp, gA, sV] = metrik_gangguan(o, tMulai, tLepas, tAkhir, r90);
        fprintf('%-24s %-18s %-18s %-22s %-18s\n', skema{k,1}, mat2str(dev,3), mat2str(tp,3), mat2str(gA,3), mat2str(sV,2));
        rows(end+1,:) = {sprintf('%.2f', Vstat(v)), skema{k,1}, 'dengan', NaN, max(tp), max(abs(gA)), max(sV), max(dev), NaN}; %#ok<SAGROW>
        simpan.(sprintf('G%d_v%d', k, v)) = o;
    end
end
tulis_csv(fullfile(dirHasil, 'tahap4_metrik_enam_skenario.csv'), ...
    {'Vstat_V','skema','gangguan','OS_maks_persen','pulih_pita1deg_maks_s','galat_akhir_maks_deg','std_Vm_diam_maks_V','simpangan_maks_deg','cadangan'}, rows);

% noise di Vm saat diam (alasan Kalman): setpoint 0, motor diam, 3 s
fprintf('\nNoise di Vm saat motor diam di setpoint (alasan memakai Kalman):\n');
for k = 1:2
    s = s0; s.mode = skema{k,2}; s.Vstat = T1.Vc;
    o = simulasi_tracking(skema{k,3}, p, @(t) 0, @(t) 0, 3, s);
    fprintf('   %-5s std Vm = %.4f V\n', skema{k,1}, std(o.V(o.t > 1)));
end

%% GRAFIK
for v = 1:numel(Vstat)
    figure('Position', [40 40 1100 800], 'Visible', 'off');
    subplot(2,2,1); hold on; for k = 1:3, o = simpan.(sprintf('S%d_v%d', k, v)); plot(o.t, o.thEnc*180/pi); end
    plot(o.t, o.r*180/pi, 'k:'); grid on; ylabel('\theta encoder (derajat)'); title(sprintf('Tanpa gangguan, Vstat %.2f V', Vstat(v)));
    legend(skema(:,1), 'Location', 'northeast');
    subplot(2,2,3); hold on; for k = 1:3, o = simpan.(sprintf('S%d_v%d', k, v)); plot(o.t, o.V); end
    grid on; ylabel('V_m (V)'); xlabel('t (s)'); ylim([-11 11]);
    subplot(2,2,2); hold on; for k = 1:3, o = simpan.(sprintf('G%d_v%d', k, v)); plot(o.t, o.thEnc*180/pi); end
    plot(o.t, o.r*180/pi, 'k:'); grid on; ylabel('\theta encoder (derajat)'); title('Dengan gangguan +3 V / -3 V');
    subplot(2,2,4); hold on; for k = 1:3, o = simpan.(sprintf('G%d_v%d', k, v)); plot(o.t, o.V); end
    o = simpan.(sprintf('G1_v%d', v)); plot(o.t, o.d, 'k--'); grid on; ylabel('V_m dan gangguan (V)'); xlabel('t (s)'); ylim([-11 11]);
    print(gcf, fullfile(dirHasil, sprintf('tahap4_enam_skenario_Vstat_%s.png', strrep(sprintf('%.2f', Vstat(v)), '.', 'p'))), '-dpng', '-r110');
end
diary off;
