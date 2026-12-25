%% TAHAP 2 - TRACKING SET POINT TIDAK NOL (STENGEL) + REGULATOR PI LQ (perbaikan 21-12-2026)
% Acuan: R. F. Stengel, Optimal Control and Estimation; kuliah MAE 546
% "Linear-Quadratic Control System Design" (nonzero set point, PI LQ regulator).
% A. Set point tidak nol (skema LQR dan LQG):
%      [x*; u*] = [Ad - I, Bd; H, 0]^-1 [0; yC]  ->  u = CF*yC - CB*x,  CF = B22 + CB*B12
% B. Regulator PI LQ (skema LQG + integrator):
%      state tambahan z(k+1) = z(k) + Ts*(y(k) - yC),  Riccati diskret pada [x; z]
%      u = CF*yC - CP*x - CI*z,  CF = B22 + CP*B12
%    Bobot Bryson Q_a = diag(Q tahap 1, 1/zMax^2), zMax disapu; dipilih dengan simulasi
%    plant nonlinier (gesekan Coulomb 0,47 V seperti model identifikasi), state sejati, profil
%    0 -> 30 -> 90 -> 0 derajat dengan tahan 8 s (sama dengan protokol uji alat).
%    Ketahanan dicek ulang dengan ambang gesekan statis 1 V (lebih berat dari alat).
%    Integrasi bersyarat (anti-windup tambahan): z hanya diintegrasikan saat |omega| <= wBand = 5 rad/s,
%    yaitu saat motor nyaris diam / tertahan gesekan statis. Tanpa ini z menumpuk selama motor
%    bergerak di transien step dan overshoot naik ke 12-18 % (dicoba, lihat log).
% Spesifikasi skema integrator: S1 sama dengan tahap 1 (|CF*90 derajat| <= Vmax, tanpa saturasi,
%    kecuali tahap 1 dijalankan dengan thPaksa), OS <= 5 %, tidak berosilasi (std Vm akhir < 0,1 V),
%    galat akhir <= 0,5 derajat; di antara yang lolos pilih yang tercepat masuk pita 1 derajat.

clear; clc; close all;
here = fileparts(mfilename('fullpath')); if isempty(here), here = pwd; end
addpath(fullfile(here, 'fungsi'));
dirHasil = fullfile(here, 'hasil');
fLog = fullfile(dirHasil, 'log_tahap2_tracking_stengel.txt'); if exist(fLog, 'file'), delete(fLog); end
diary(fLog); diary on;
T1 = load(fullfile(dirHasil, 'tahap1_lqr_diskret.mat'));
Ad = T1.Ad; Bd = T1.Bd; H = T1.H; Ts = T1.Ts; Vmax = T1.Vmax; p = T1.p; Q = T1.Q; Rw = T1.Rw; K = T1.K;

%% A. SET POINT TIDAK NOL
[CF, xs, us, B12, B22] = gain_umpan_maju(Ad, Bd, H, K);
fprintf('A. Set point tidak nol (Stengel), thetaMax = %.4f rad\n', T1.thPilih);
fprintf('   [Ad - I, Bd; H, 0]^-1 -> B12 = %s, B22 = %.4g\n', mat2str(B12.', 5), B22);
fprintf('   x* = B12*yC = [1; 0]*yC (posisi = setpoint, diam),  u* = B22*yC = 0 (plant punya integrator)\n');
fprintf('   CB = K = [%.4f  %.4f],  CF = B22 + K*B12 = %.4f\n', K, CF);
fprintf('   Hukum kendali: V = %.4f*r - (%.4f*theta + %.4f*omega)\n', CF, K);
% pembanding: LQ tracker tunak (Riccati + vektor bantu) dengan bobot galat keluaran
Qy = Q(1,1); [Kt, St] = hitung_dlqr(Ad, Bd, H.'*Qy*H, Rw);
Ft = (Bd.'*St*Bd + Rw) \ (Bd.' * ((eye(2) - (Ad - Bd*Kt).') \ (H.'*Qy)));
fprintf('   Cek: LQ tracker tunak (Q pada galat keluaran) K = [%.4f %.4f], F = %.4f -> F = K1, sama dengan CF\n\n', Kt, Ft);

%% B. REGULATOR PI LQ
Aa = [Ad, zeros(2,1); Ts*H, 1]; Ba = [Bd; 0];
fprintf('B. PI LQ: Aa = %s, Ba = %s\n', mat2str(Aa, 5), mat2str(Ba.', 5));
fprintf('   Keterkendalian augmentasi: rank [Ba AaBa Aa^2Ba] = %d dari 3\n', rank([Ba, Aa*Ba, Aa^2*Ba]));
zMax = [0.5 0.2 0.1 0.05 0.02 0.01];
s = struct('Ts', Ts, 'Vmax', Vmax, 'mode', 'ideal', 'Nenc', 1440, 'Rt', 0, 'sigT', 0, 'Vc', T1.Vc, 'seed', 1, 'Vstat', T1.Vc);
rFun = @(t) (t >= 0.5)*30*pi/180 + (t >= 4.5)*60*pi/180 - (t >= 8.5)*90*pi/180;
tStep = [0.5 4.5 8.5]; Tsim = 12.5; wBand = 5;
% pembanding tanpa integrator
o0 = simulasi_tracking(struct('CB', K, 'CF', CF, 'CI', 0), p, rFun, @(t) 0, Tsim, s);
hasil = []; hs = cell(numel(zMax), 1);
fprintf('\n%-6s %-24s %-8s %-8s %-30s | %-6s %-8s %-8s %-7s\n', 'zMax', 'CP', 'CI', 'CF', 'kutub z', 'OSmax', 't1deg', 'galatAk', 'stdV');
for j = 1:numel(zMax)
    Qa = blkdiag(Q, 1/zMax(j)^2);
    [Ka, Sa, za] = hitung_dlqr(Aa, Ba, Qa, Rw);
    CP = Ka(1:2); CI = Ka(3); CFi = gain_umpan_maju(Ad, Bd, H, CP);
    o = simulasi_tracking(struct('CB', CP, 'CF', CFi, 'CI', CI, 'wBand', wBand), p, rFun, @(t) 0, Tsim, s);
    if j == 1   % tunjukkan efek tanpa integrasi bersyarat
        oT = simulasi_tracking(struct('CB', CP, 'CF', CFi, 'CI', CI), p, rFun, @(t) 0, Tsim, s);
        OST = metrik_profil(oT, tStep, Tsim);
        fprintf('   (zMax %.2f TANPA integrasi bersyarat: OS %s %%)\n', zMax(j), mat2str(OST, 3));
    end
    hs{j} = o;
    [OS, t1, gA, sV] = metrik_profil(o, tStep, Tsim);
    fprintf('%-6.2f [%8.4f %7.4f]      %-8.3f %-8.4f %-30s | %6.1f %8.3f %8.3f %7.3f\n', zMax(j), CP, CI, CFi, ...
        mat2str(za.', 4), max(OS), max(t1), max(abs(gA)), max(sV));
    hasil = [hasil; zMax(j), CP, CI, CFi, max(abs(log(za)/Ts)), min(abs(log(za)/Ts)), OS, t1, gA, sV]; %#ok<AGROW>
end
[OS0, t10, gA0, sV0] = metrik_profil(o0, tStep, Tsim);
fprintf('%-6s %-24s %-8s %-8.4f %-30s | %6.1f %8.3f %8.3f %7.3f\n', 'tanpa', mat2str(K, 4), '0', CF, '-', max(OS0), max(t10), max(abs(gA0)), max(sV0));
judul = {'zMax','CP1','CP2','CI','CF','kutub_cepat_rad_s','kutub_lambat_rad_s','OS30','OS90','OS0','t1deg30','t1deg90','t1deg0', ...
    'galat_akhir30_deg','galat_akhir90_deg','galat_akhir0_deg','stdV30','stdV90','stdV0'};
tulis_csv(fullfile(dirHasil, 'tahap2_pilihan_zmax.csv'), judul, hasil);

s1ok = T1.izinkanSaturasi | (hasil(:,5)*pi/2 <= Vmax + 1e-9);
lolos = find(s1ok & max(hasil(:,8:10), [], 2) <= 5 & max(abs(hasil(:,14:16)), [], 2) <= 0.5 & max(hasil(:,17:19), [], 2) < 0.1);
if isempty(lolos), error('Tidak ada zMax yang memenuhi spesifikasi integrator'); end
[~, j] = min(max(hasil(lolos, 11:13), [], 2)); pilih = lolos(j);
zPilih = zMax(pilih);
Qa = blkdiag(Q, 1/zPilih^2);
[Ka, Sa, za] = hitung_dlqr(Aa, Ba, Qa, Rw);
CP = Ka(1:2); CI = Ka(3); CFi = gain_umpan_maju(Ad, Bd, H, CP);
fprintf('\nDIPILIH zMax = %.3f rad.s: CP = [%.4f %.4f], CI = %.4f, CF = %.4f, kutub z = %s\n', zPilih, CP, CI, CFi, mat2str(za.', 4));
fprintf('   Hukum kendali: V = %.4f*r - (%.4f*theta + %.4f*omega) - %.4f*z\n', CFi, CP, CI);
fprintf('   z += Ts*(theta_enc - r) hanya bila |omega| <= %g rad/s dan tidak memperdalam saturasi\n', wBand);
s1 = s; s1.Vstat = 1.0;
o1 = simulasi_tracking(struct('CB', CP, 'CF', CFi, 'CI', CI, 'wBand', wBand), p, rFun, @(t) 0, Tsim, s1);
[OS1, t11, gA1, sV1] = metrik_profil(o1, tStep, Tsim);
fprintf('   Cek ketahanan, ambang gesekan statis 1 V: OS %s %%, pita 1 derajat %s s, galat akhir %s derajat, std V %s V\n', ...
    mat2str(OS1, 3), mat2str(t11, 3), mat2str(gA1, 3), mat2str(sV1, 3));
fprintf('   Desain lama (tahap 4): Ki = 20 dengan kutub integral -1 rad/s (lambat, ts 1,4-2 s di alat)\n');

figure('Name', 'Tahap 2', 'Position', [60 60 1000 700], 'Visible', 'off');
subplot(3,1,1); hold on; plot(o0.t, o0.theta*180/pi, 'k');
for j = 1:numel(zMax), plot(hs{j}.t, hs{j}.theta*180/pi); end
plot(o0.t, o0.r*180/pi, 'k:'); grid on; ylabel('\theta (derajat)');
legend([{'tanpa integrator'}, arrayfun(@(x) sprintf('z_{max} = %.2f', x), zMax, 'UniformOutput', false)], 'Location', 'northeast');
title('Set point tidak nol + PI LQ (Stengel), state sejati, gesekan Coulomb 0,47 V');
subplot(3,1,2); hold on; plot(o0.t, (o0.r - o0.theta)*180/pi, 'k');
for j = 1:numel(zMax), plot(hs{j}.t, (hs{j}.r - hs{j}.theta)*180/pi); end
grid on; ylim([-6 6]); ylabel('galat (derajat)');
subplot(3,1,3); hold on; plot(o0.t, o0.V, 'k');
for j = 1:numel(zMax), plot(hs{j}.t, hs{j}.V); end
grid on; ylim([-11 11]); ylabel('V_m (V)'); xlabel('t (s)');
print(gcf, fullfile(dirHasil, 'tahap2_pilihan_zmax.png'), '-dpng', '-r110');

save(fullfile(dirHasil, 'tahap2_tracking_stengel.mat'), 'CF', 'B12', 'B22', 'K', 'Aa', 'Ba', 'zMax', 'hasil', 'zPilih', 'Qa', 'CP', 'CI', 'CFi', 'za', 'wBand');
diary off;
