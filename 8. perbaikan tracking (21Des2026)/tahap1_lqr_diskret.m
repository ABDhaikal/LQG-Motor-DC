%% TAHAP 1 - LQR DISKRET DAN PEMILIHAN ULANG THETA MAX (perbaikan 21-12-2026)
% Koreksi dosen: (1) LQR dirancang diskret, (2) cek apakah theta max memenuhi.
% Langkah:
%   1. Model tahap 3 -> diskret ZOH Ts = 5 ms (Ad, Bd), cek keterkendalian diskret
%   2. Bobot Bryson sama dengan tahap 4: Q = diag(1/thMax^2, 1/wMax^2), R = 1/Vmax^2
%      thMax dicoba 2; pi/2; 1; 0,5; 0,2; 0,1 rad (pi/2 = step uji terbesar 90 derajat)
%   3. K diskret dari DARE (dlqr), dibandingkan dengan K kontinu tahap 4 (lqr)
%   4. Cek syarat Bryson untuk step uji: galat awal |r| <= thMax dan |CF*r| <= Vmax
%      (CF = gain umpan maju Stengel, tahap 2; untuk plant posisi CF = K1)
%   5. Simulasi step 30 dan 90 derajat, plant nonlinier, state sejati (desain murni)
% Spesifikasi (ditulis sebelum memilih):
%   S1 tidak saturasi pada step uji terbesar (90 derajat)  -> konsisten dengan R = 1/Vmax^2
%   S2 overshoot <= 5 %
%   S3 dari opsi yang lolos S1 dan S2, pilih thMax terkecil (bobot posisi terbesar yang
%      masih konsisten dengan Bryson). Hasilnya thMax = step uji terbesar (pi/2 rad).
% Galat tunak akibat gesekan statis TIDAK dipakai untuk memilih Q: itu tugas integrator (skema 3).

clear; clc; close all;
% Opsi: kosongkan untuk mengikuti S1-S3 (Bryson konsisten, tanpa saturasi).
% Isi angka (mis. 0.5) untuk memaksa thetaMax tertentu dan MENERIMA saturasi singkat di awal step.
thPaksa = [];
here = fileparts(mfilename('fullpath')); if isempty(here), here = pwd; end
addpath(fullfile(here, 'fungsi'));
dirHasil = fullfile(here, 'hasil'); if ~exist(dirHasil, 'dir'), mkdir(dirHasil); end
fLog = fullfile(dirHasil, 'log_tahap1_lqr_diskret.txt'); if exist(fLog, 'file'), delete(fLog); end
diary(fLog); diary on;

M3 = load(fullfile(here, '..', '3. penyusunan state space', 'hasil', 'model_state_space.mat'));
A = M3.A; B = M3.B;
p = struct('R', M3.R, 'Ke', M3.Ke, 'Kt', M3.Kt, 'b', M3.b, 'Tc', M3.Tc, 'J', M3.J);
Ts = 0.005; Vmax = 10; wMax = 100; Rw = 1/Vmax^2; H = [1 0];
[Ad, Bd] = diskretisasi(A, B, Ts);
fprintf('Model tahap 3: A = %s, B = %s\n', mat2str(A, 6), mat2str(B, 6));
fprintf('Diskret ZOH Ts = %g s: Ad = %s, Bd = %s\n', Ts, mat2str(Ad, 6), mat2str(Bd, 6));
Co = [Bd, Ad*Bd];
fprintf('Keterkendalian diskret [Bd AdBd]: rank %d dari 2, det = %.3e\n\n', rank(Co), det(Co));

thMax = [2, pi/2, 1, 0.5, 0.2, 0.1];   % untuk menguji opsi lain, ubah daftar ini
rUji = [30 90]*pi/180;
Vc = p.Tc*p.R/p.Kt;
sim = struct('Ts', Ts, 'Vmax', Vmax, 'mode', 'ideal', 'Nenc', 1440, 'Rt', 0, 'sigT', 0, 'Vc', Vc, 'seed', 1);
hasil = []; simpan = cell(numel(thMax), 2);
fprintf('%-7s %-20s %-20s %-24s %-8s %-9s %-9s\n', 'thMax', 'K kontinu (lqr)', 'K diskret (dlqr)', 'kutub diskret z', 'CF', 'CF*90deg', 'Bryson?');
for k = 1:numel(thMax)
    Q = diag([1/thMax(k)^2, 1/wMax^2]);
    Kc = hitung_lqr_c(A, B, Q, Rw);
    [Kd, S, z] = hitung_dlqr(Ad, Bd, Q, Rw);
    CF = gain_umpan_maju(Ad, Bd, H, Kd);
    ok = (max(rUji) <= thMax(k) + 1e-9) && (abs(CF*max(rUji)) <= Vmax);
    fprintf('%-7.3f [%7.3f %6.4f]   [%7.3f %6.4f]   %-24s %-8.3f %-9.2f %s\n', thMax(k), Kc, Kd, ...
        mat2str(z.', 4), CF, CF*max(rUji), char(ok*'ya   ' + ~ok*'tidak'));
    sc = log(z)/Ts;
    baris = [thMax(k), Kc, Kd, real(sc(1)), abs(imag(sc(1))), CF];
    for j = 1:numel(rUji)
        r = rUji(j);
        o = simulasi_tracking(struct('CB', Kd, 'CF', CF, 'CI', 0), p, @(t) r*(t >= 0.05), @(t) 0, 1.5, ...
            setfield(sim, 'Vstat', Vc));
        kk = o.t >= 0.05; m = kinerja(o.t(kk) - 0.05, o.theta(kk), r, o.V(kk));
        tSat = sum(abs(o.V) >= Vmax - 1e-9) * 1e-4;
        baris = [baris, m.OS, m.tr, m.ts, m.ess*180/pi, m.umax, tSat]; %#ok<AGROW>
        simpan{k,j} = o;
    end
    hasil = [hasil; baris, ok]; %#ok<AGROW>
end
judul = {'thetaMax_rad','Kc1','Kc2','Kd1','Kd2','Re_kutub_rad_s','Im_kutub_rad_s','CF', ...
    'OS30_persen','tr30_s','ts30_s','galat30_deg','umax30_V','tsat30_s', ...
    'OS90_persen','tr90_s','ts90_s','galat90_deg','umax90_V','tsat90_s','syarat_Bryson'};
tulis_csv(fullfile(dirHasil, 'tahap1_pilihan_thetamax.csv'), judul, hasil);

fprintf('\nSimulasi step (plant nonlinier, gesekan Coulomb 0,47 V, state sejati, K diskret + CF):\n');
fprintf('%-7s | %-6s %-6s %-6s %-7s %-6s | %-6s %-6s %-6s %-7s %-6s %-7s\n', 'thMax', 'OS30', 'ts30', 'gal30', 'umax30', 'sat30', ...
    'OS90', 'ts90', 'gal90', 'umax90', 'sat90', 'Bryson');
for k = 1:size(hasil,1)
    h = hasil(k,:);
    fprintf('%-7.3f | %6.1f %6.3f %6.2f %7.2f %6.3f | %6.1f %6.3f %6.2f %7.2f %6.3f %-7d\n', h(1), h(9), h(11), h(12), h(13), h(14), ...
        h(15), h(17), h(18), h(19), h(20), h(21));
end

% pemilihan sesuai spesifikasi S1-S3
lolos = find(hasil(:,21) == 1 & hasil(:,20) == 0 & hasil(:,15) <= 5 & hasil(:,9) <= 5);
if isempty(lolos), error('Tidak ada opsi yang memenuhi S1-S2'); end
[~, j] = min(hasil(lolos, 1)); pilih = lolos(j);
if ~isempty(thPaksa)
    pilih = find(abs(thMax - thPaksa) < 1e-9, 1);
    fprintf('\nPERHATIAN: thetaMax dipaksa %.3f rad, saturasi di awal step diterima (S1 tidak dipenuhi).\n', thPaksa);
end
izinkanSaturasi = ~isempty(thPaksa);
thPilih = thMax(pilih);
Q = diag([1/thPilih^2, 1/wMax^2]);
[K, S, zK] = hitung_dlqr(Ad, Bd, Q, Rw);
CF = gain_umpan_maju(Ad, Bd, H, K);
fprintf('\nDIPILIH thetaMax = %.4f rad (%.1f derajat): Q = diag(%.4f, %.0e), R = %.2f\n', thPilih, thPilih*180/pi, Q(1,1), Q(2,2), Rw);
fprintf('   K diskret = [%.4f  %.4f], CF = %.4f, kutub z = %s (setara s = %s rad/s)\n', K, CF, mat2str(zK.', 4), mat2str((log(zK)/Ts).', 4));
fprintf('   Desain lama (tahap 4): thetaMax 0,5 rad, K kontinu [20 0,3578] -> CF*90deg = 31,4 V (melanggar R = 1/10^2)\n');
fprintf('   K diskret untuk thetaMax 0,5 rad = [%.4f %.4f] (22 %% lebih kecil dari K kontinu)\n', hasil(thMax == 0.5, 4:5));

%% GRAFIK
figure('Name', 'Tahap 1', 'Position', [60 60 1000 650], 'Visible', 'off');
subplot(2,1,1); hold on;
for k = 1:numel(thMax), o = simpan{k,2}; plot(o.t, o.theta*180/pi); end
plot([0 1.5], [90 90], 'k--'); grid on; ylabel('\theta (derajat)');
legend(arrayfun(@(x) sprintf('\\theta_{max} = %.2f rad', x), thMax, 'UniformOutput', false), 'Location', 'southeast');
title('Step 90 derajat, K diskret (dlqr) + C_F, plant dengan gesekan Coulomb');
subplot(2,1,2); hold on;
for k = 1:numel(thMax), o = simpan{k,2}; plot(o.t, o.V); end
grid on; ylabel('V_m (V)'); xlabel('t (s)'); ylim([-11 11]);
print(gcf, fullfile(dirHasil, 'tahap1_step90_pilihan_thetamax.png'), '-dpng', '-r110');

save(fullfile(dirHasil, 'tahap1_lqr_diskret.mat'), 'A', 'B', 'Ad', 'Bd', 'H', 'Ts', 'Vmax', 'wMax', 'Rw', 'p', 'Vc', ...
    'thMax', 'hasil', 'pilih', 'thPilih', 'Q', 'K', 'S', 'zK', 'CF', 'izinkanSaturasi');
diary off;
