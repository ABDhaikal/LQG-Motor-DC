%% Simulasi dua skema uji posisi sebelum dijalankan di alat (18-12-2026)
%   Skema A : LQG + integrator (LQI + Kalman, anti-windup)   -> VI Uji6A_LQG_integrator.vi
%   Skema B : LQR tanpa Kalman tanpa integrator               -> VI Uji6B_LQR_tanpa_Kalman.vi
%   Pembanding: LQG tanpa integrator (Uji6_LQG.vi yang sudah diuji).
% Gain TIDAK didesain ulang: K dan LQI dari tahap 4, Kalman dari tahap 5.
% Ki LQI juga dihitung untuk beberapa zMax untuk melihat kecepatan integrator.
% Profil setpoint seperti run1 di alat: 0 -> 30 (t=1 s) -> 90 (t=5 s) -> 0 derajat (t=9 s), 4 s per step.
% Metrik dihitung dari theta ENCODER (yang terukur di alat, sama dengan olah_uji6.m);
% kolom geser_enc = theta encoder - theta sejati (salah arah encoder jalur A saat berbalik).
% Integrator memakai galat encoder: z += (theta_enc - r)*Ts (keluaran terukur, standar LQI).
% Dua plant: gesekan statis = Coulomb saja (seperti tahap 4/5, 0,47 V) dan ambang 1 V (mendekati alat).

clear; clc; close all;
here = fileparts(mfilename('fullpath')); if isempty(here), here = pwd; end
addpath(fullfile(here, 'fungsi'));
addpath(fullfile(here, '..', '4. penyusunan LQR', 'fungsi'));   % hitung_lqr, kinerja
dirHasil = fullfile(here, '3. Hasil', 'simulasi dua skema');
if ~exist(dirHasil, 'dir'), mkdir(dirHasil); end
fLog = fullfile(dirHasil, 'log_simulasi_dua_skema.txt'); if exist(fLog, 'file'), delete(fLog); end
diary(fLog); diary on;

M4 = load(fullfile(here, '..', '4. penyusunan LQR', 'hasil', 'gain_lqr.mat'));
M5 = load(fullfile(here, '..', '5. penyusunan Kalman filter', 'hasil', 'kalman_lqg.mat'));
K = M4.K; p = M4.p; Ts = M4.Ts; Vmax = M4.Vmax;
s0 = struct('Ad', M5.Ad, 'Bd', M5.Bd, 'M', M5.M, 'Rt', M5.Rt, 'sigT', M5.sigT, ...
            'Nenc', M5.Nenc, 'Vc', M5.Vc, 'seed', 1);
fprintf('LQR K = [%.4f %.4f]\n', K);
fprintf('LQI tahap 4 (zMax 0,5): K = [%.4f %.4f], Ki = %.4f\n', M4.KI, M4.Ki);

% LQI untuk beberapa zMax (bobot integral 1/zMax^2), Q dan R lain tetap
zMax = [0.5 0.2 0.1 0.05];
KIz = zeros(numel(zMax), 2); Kiz = zeros(numel(zMax), 1);
fprintf('\n%-8s %-22s %-8s %s\n', 'zMax', 'K', 'Ki', 'kutub loop tertutup');
for j = 1:numel(zMax)
    Qa = blkdiag(M4.Q, 1/zMax(j)^2);
    Ka = hitung_lqr(M4.Aa, M4.Ba, Qa, M4.R_lqr);
    KIz(j,:) = Ka(1:2); Kiz(j) = Ka(3);
    fprintf('%-8.2f [%8.4f %7.4f]   %-8.3f %s\n', zMax(j), Ka(1:2), Ka(3), mat2str(eig(M4.Aa - M4.Ba*Ka).', 4));
end

rFun = @(t) (t >= 1)*30*pi/180 + (t >= 5)*60*pi/180 - (t >= 9)*90*pi/180;
tStep = [1 5 9]; Tsim = 13;
Vstat = [M5.Vc, 1.0];
skn = {};   % nama, mode, K, Ki
skn(end+1,:) = {'LQG tanpa integrator (Uji6)', 'lqg', K, 0};
for j = 1:numel(zMax)
    skn(end+1,:) = {sprintf('A: LQG+integrator zMax %.2f (Ki %.1f)', zMax(j), Kiz(j)), 'lqg', KIz(j,:), Kiz(j)}; %#ok<SAGROW>
end
skn(end+1,:) = {'B: LQR tanpa Kalman', 'mentah', K, 0};

tab = table(); hs = cell(size(skn,1), numel(Vstat));
for v = 1:numel(Vstat)
    fprintf('\n=== Plant dengan ambang gesekan statis %.2f V ===\n', Vstat(v));
    fprintf('%-38s %7s %6s %7s %7s %8s %8s %8s %7s %8s\n', 'skema', 'step', 'OS%', 'tr', 'ts2%', 'galat1s', 'galat4s', 'geserEnc', 'stdV', 'ts1deg');
    for k = 1:size(skn,1)
        s = s0; s.mode = skn{k,2}; s.Vstat = Vstat(v);
        o = simulasi_skema(skn{k,3}, skn{k,4}, p, rFun, Tsim, Ts, Vmax, s);
        hs{k,v} = o;
        for j = 1:numel(tStep)
            a = find(o.t >= tStep(j), 1); if j < numel(tStep), b = find(o.t >= tStep(j+1), 1) - 1; else, b = numel(o.t); end
            r0 = o.r(a-1); r1 = o.r(a); dr = r1 - r0; kk = a:b; tt = o.t(kk) - o.t(a);
            m = kinerja(tt, (o.thEnc(kk) - r0)*sign(dr), abs(dr), o.V(kk));
            g1 = (r1 - o.thEnc(a + round(1/1e-4) - 1))*180/pi;     % galat encoder 1 s setelah step
            gE = (r1 - o.thEnc(b))*180/pi;                          % galat encoder di akhir segmen (4 s)
            gs = (o.thEnc(b) - o.theta(b))*180/pi;                  % geser encoder terhadap posisi sejati
            i1 = find(abs(o.thEnc(kk) - r1) > 1*pi/180, 1, 'last'); t1 = tt(min(i1+1, numel(tt)));
            if isempty(i1), t1 = 0; end
            sV = std(o.V(b-5000:b));
            fprintf('%-38s %3g->%-3g %6.1f %7.3f %7.3f %8.2f %8.2f %8.2f %7.3f %8.3f\n', skn{k,1}, r0*180/pi, r1*180/pi, m.OS, m.tr, m.ts, g1, gE, gs, sV, t1);
            tab = [tab; table(Vstat(v), string(skn{k,1}), skn{k,4}, r0*180/pi, r1*180/pi, m.OS, m.tr, m.ts, g1, gE, gs, sV, t1, ...
                'VariableNames', {'Vstat_V','skema','Ki','dari_deg','ke_deg','OS_persen','tr_s','ts_2persen_s', ...
                'galat_enc_1s_deg','galat_enc_4s_deg','geser_enc_deg','std_Vm_0p5s_akhir','t_masuk_pita_1deg_s'})]; %#ok<AGROW>
        end
    end
end
writetable(tab, fullfile(dirHasil, 'simulasi_dua_skema_metrik.csv'));

%% GRAFIK: tiap plant, skema terpilih
pilih = [1, 2, numel(zMax)+2];       % LQG tanpa integrator, A (Ki tahap 4), B
for v = 1:numel(Vstat)
    figure('Position', [40 40 1100 750], 'Name', sprintf('Vstat %.2f', Vstat(v)));
    warna = lines(numel(pilih));
    subplot(3,1,1); hold on;
    for j = 1:numel(pilih), o = hs{pilih(j),v}; plot(o.t, o.thEnc*180/pi, 'Color', warna(j,:)); end
    plot(o.t, o.r*180/pi, 'k:'); grid on; ylabel('\theta encoder (derajat)'); legend([skn(pilih,1); {'setpoint'}], 'Location', 'northeast');
    title(sprintf('Simulasi profil 0\\rightarrow30\\rightarrow90\\rightarrow0°, ambang gesekan statis %.2f V', Vstat(v)));
    subplot(3,1,2); hold on;
    for j = 1:numel(pilih), o = hs{pilih(j),v}; plot(o.t, (o.r - o.thEnc)*180/pi, 'Color', warna(j,:)); end
    grid on; ylim([-5 5]); ylabel('galat r - \theta_{enc} (derajat)');
    subplot(3,1,3); hold on;
    for j = 1:numel(pilih), o = hs{pilih(j),v}; plot(o.t, o.V, 'Color', warna(j,:)); end
    grid on; ylim([-Vmax-1 Vmax+1]); ylabel('V_m (V)'); xlabel('t (s)');
    saveas(gcf, fullfile(dirHasil, sprintf('grafik_simulasi_dua_skema_Vstat_%s.png', strrep(sprintf('%.2f', Vstat(v)), '.', 'p'))));
end
save(fullfile(dirHasil, 'gain_dua_skema.mat'), 'K', 'zMax', 'KIz', 'Kiz', 'Vstat', 'tab');
diary off;
