%% 4. PENYUSUNAN KENDALI LQR - kendali posisi motor DC QNET
% Langkah sesuai flowchart:
%   1. Ambil model A, B dari tahap 3 (hasil/model_state_space.mat), cek keterkendalian
%   2. Tentukan bobot Q dan R (aturan Bryson), beberapa pilihan untuk dibandingkan
%   3. Hitung K dengan lqr (+ varian dengan integrator / LQI)
%   4. Simulasi respons step posisi: saturasi +/-10 V, gesekan Coulomb,
%      pengendali digital 5 ms (sama dengan sampling VI LabVIEW)
% State x = [theta; omega], input u = Vm (V). Hukum kendali u = -K (x - [r; 0]).

clear; clc; close all;
here = fileparts(mfilename('fullpath'));
if isempty(here), here = pwd; end
addpath(fullfile(here, 'fungsi'));
dirHasil = fullfile(here, 'hasil');
if ~exist(dirHasil, 'dir'), mkdir(dirHasil); end
fLog = fullfile(dirHasil, 'log_penyusunan_lqr.txt'); if exist(fLog, 'file'), delete(fLog); end
diary(fLog); diary on;

%% 1. MODEL DARI TAHAP 3
fileModel = fullfile(here, '..', '3. penyusunan state space', 'hasil', 'model_state_space.mat');
M = load(fileModel);
A = M.A; B = M.B;
p = struct('R', M.R, 'Ke', M.Ke, 'Kt', M.Kt, 'b', M.b, 'Tc', M.Tc, 'J', M.J);
fprintf('Model dari tahap 3 (%s):\n', M.metode);
disp('A ='); disp(A); disp('B ='); disp(B);

Co = [B, A*B];
fprintf('Matriks keterkendalian [B AB]: rank = %d dari %d -> %s\n\n', rank(Co), size(A,1), ...
    string(rank(Co) == size(A,1)).replace("true", "TERKENDALI").replace("false", "TIDAK terkendali"));

%% 2-3. PILIHAN BOBOT (BRYSON) DAN GAIN LQR
Vmax  = 10;          % batas tegangan motor (V)
Ts    = 0.005;       % periode pengendali digital (s) = sampling VI
r     = pi/2;        % referensi step posisi 90 derajat (rad)
Tsim  = 2;           % durasi simulasi (s)
wMax  = 100;         % kecepatan maksimum yang "diizinkan" (rad/s)
thMax = [2, 1, 0.5, 0.2, 0.1];   % galat posisi maksimum yang diizinkan (rad)
Rw    = 1/Vmax^2;    % R = 1/umax^2

hasil = table();
sim = cell(numel(thMax), 1);
for k = 1:numel(thMax)
    Q = diag([1/thMax(k)^2, 1/wMax^2]);
    [K, P] = hitung_lqr(A, B, Q, Rw);
    kutub = eig(A - B*K);
    s = simulasi_posisi(K, 0, p, r, Tsim, Ts, Vmax, true);
    m = kinerja(s.t, s.theta, r, s.V);
    sim{k} = s;
    hasil = [hasil; table(k, thMax(k), Q(1,1), Q(2,2), Rw, K(1), K(2), ...
        real(kutub(1)), real(kutub(2)), m.OS, m.tr, m.ts, m.ess, m.IAE, m.umax, ...
        'VariableNames', {'opsi','thetaMax_rad','Q11','Q22','R','K1','K2', ...
        'kutub1','kutub2','OS_persen','tr_s','ts_s','ess_rad','IAE','umax_V'})]; %#ok<AGROW>
end
disp('Perbandingan pilihan Q/R (LQR tanpa integrator, plant dengan gesekan Coulomb):');
disp(hasil);

% pilihan: waktu tunak tercepat dengan overshoot < 5 %
ok = find(hasil.OS_persen < 5 & ~isnan(hasil.ts_s));
[~, j] = min(hasil.ts_s(ok)); pilih = ok(j);
Qp = diag([hasil.Q11(pilih), hasil.Q22(pilih)]);
Kp = [hasil.K1(pilih), hasil.K2(pilih)];
fprintf('Dipilih opsi %d (thetaMax = %.2f rad): K = [%.4f  %.4f]\n\n', pilih, thMax(pilih), Kp);

%% 3b. VARIAN DENGAN INTEGRATOR (LQI) UNTUK MENGHILANGKAN GALAT AKIBAT GESEKAN
Aa = [A, zeros(2,1); 1, 0, 0];
Ba = [B; 0];
zMax = 0.5;                                   % integral galat yang diizinkan (rad.s)
Qa = blkdiag(Qp, 1/zMax^2);
Ka = hitung_lqr(Aa, Ba, Qa, Rw);
KI = Ka(1:2); Ki = Ka(3);
sI = simulasi_posisi(KI, Ki, p, r, Tsim, Ts, Vmax, true);
mI = kinerja(sI.t, sI.theta, r, sI.V);
s0 = simulasi_posisi(Kp, 0, p, r, Tsim, Ts, Vmax, false);   % model linier ideal
m0 = kinerja(s0.t, s0.theta, r, s0.V);
fprintf('LQI: K = [%.4f  %.4f], Ki = %.4f, kutub = %s\n', KI, Ki, mat2str(eig(Aa - Ba*Ka).', 4));
fprintf('%-34s %8s %8s %8s %10s %8s\n', 'skenario', 'OS(%)', 'tr(s)', 'ts(s)', 'ess(rad)', 'umax(V)');
fprintf('%-34s %8.2f %8.3f %8.3f %10.4f %8.2f\n', 'LQR, model linier (tanpa gesek)', m0.OS, m0.tr, m0.ts, m0.ess, m0.umax);
mp = kinerja(sim{pilih}.t, sim{pilih}.theta, r, sim{pilih}.V);
fprintf('%-34s %8.2f %8.3f %8.3f %10.4f %8.2f\n', 'LQR, dengan gesekan Coulomb', mp.OS, mp.tr, mp.ts, mp.ess, mp.umax);
fprintf('%-34s %8.2f %8.3f %8.3f %10.4f %8.2f\n\n', 'LQI, dengan gesekan Coulomb', mI.OS, mI.tr, mI.ts, mI.ess, mI.umax);

%% GRAFIK
figure('Name', 'Perbandingan Q/R', 'Position', [60 60 1000 650]);
subplot(2,1,1); hold on;
for k = 1:numel(thMax)
    plot(sim{k}.t, sim{k}.theta*180/pi, 'DisplayName', sprintf('\\theta_{max}=%.2f rad', thMax(k)));
end
yline(r*180/pi, 'k--', 'HandleVisibility', 'off'); grid on; ylabel('\theta (derajat)');
title('Respons step posisi 90° untuk beberapa Q (R = 1/10^2), plant dengan gesekan Coulomb'); legend('Location', 'southeast');
subplot(2,1,2); hold on;
for k = 1:numel(thMax), plot(sim{k}.t, sim{k}.V); end
grid on; ylabel('V_m (V)'); xlabel('t (s)'); ylim([-Vmax-1, Vmax+1]);
saveas(gcf, fullfile(dirHasil, 'grafik_perbandingan_QR.png'));

figure('Name', 'LQR vs LQI', 'Position', [80 40 1000 650]);
subplot(2,1,1); hold on;
plot(s0.t, s0.theta*180/pi, 'DisplayName', 'LQR, model linier');
plot(sim{pilih}.t, sim{pilih}.theta*180/pi, 'DisplayName', 'LQR, dengan gesekan');
plot(sI.t, sI.theta*180/pi, 'DisplayName', 'LQI, dengan gesekan');
yline(r*180/pi, 'k--', 'HandleVisibility', 'off'); grid on; ylabel('\theta (derajat)'); legend('Location', 'southeast');
title(sprintf('Opsi terpilih (\\theta_{max} = %.2f rad): LQR vs LQI', thMax(pilih)));
subplot(2,1,2); hold on;
plot(s0.t, s0.V); plot(sim{pilih}.t, sim{pilih}.V); plot(sI.t, sI.V);
grid on; ylabel('V_m (V)'); xlabel('t (s)');
saveas(gcf, fullfile(dirHasil, 'grafik_LQR_vs_LQI.png'));

%% SIMPAN
writetable(hasil, fullfile(dirHasil, 'perbandingan_QR.csv'));
K = Kp; Q = Qp; R_lqr = Rw;
save(fullfile(dirHasil, 'gain_lqr.mat'), 'K', 'Q', 'R_lqr', 'KI', 'Ki', 'Qa', 'A', 'B', 'Aa', 'Ba', ...
    'Vmax', 'Ts', 'r', 'thMax', 'pilih', 'hasil', 'p');
fprintf('Hasil tersimpan di folder: %s\n', dirHasil);
diary off;
