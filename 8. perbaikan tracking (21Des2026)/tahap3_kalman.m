%% TAHAP 3 - KALMAN FILTER UNTUK STRUKTUR TRACKING (perbaikan 21-12-2026)
% Yang TIDAK diubah dari tahap 5 (diambil dari kalman_lqg.mat): model diskret Ad, Bd, noise proses
% masuk lewat input (G = B), Rn encoder (kuantisasi) dan Rn tacho (Uji 1), Qn awal dari residu PRBS,
% skala encoder kappa.
% Yang diubah:
%   1. Kutub pengendali sekarang dari LQR diskret tahap 1 dan PI LQ tahap 2 (lebih lambat dari desain
%      lama -55 rad/s), jadi Qn ditala ulang dengan aturan yang sama: kutub estimator 2-5x lebih cepat
%      dari kutub pengendali tercepat, di dalamnya fit omega terbaik (estimator encoder saja vs tacho)
%      pada 5 file PRBS validasi.
%   2. Dalam struktur tracking, prediksi Kalman memakai u total yang dikirim ke motor:
%      u = CF*r - CB*xh - CI*z (lalu dikurangi offset Coulomb seperti tahap 5). Gain umpan maju tidak
%      mengubah kutub estimator maupun kutub pengendali (prinsip pemisahan).
% ALASAN MEMAKAI KALMAN (untuk slide): bukan karena state tidak terukur (theta dan omega sama-sama
%   terukur, C = I), tetapi karena (a) noise tacho std 0,84 rad/s masuk langsung ke Vm lewat CB2,
%   (b) encoder kasar (0,25 derajat) dan tanpa arah, sehingga kedua sensor perlu dipadukan dengan
%   bobot sesuai varians noisenya, (c) dalam kerangka LQG Kalman adalah estimator varians minimum.
%   Angkanya dihitung di tahap 4 (std Vm saat diam dengan dan tanpa Kalman).

clear; clc; close all;
here = fileparts(mfilename('fullpath')); if isempty(here), here = pwd; end
addpath(fullfile(here, 'fungsi'));
dirHasil = fullfile(here, 'hasil');
fLog = fullfile(dirHasil, 'log_tahap3_kalman.txt'); if exist(fLog, 'file'), delete(fLog); end
diary(fLog); diary on;
T1 = load(fullfile(dirHasil, 'tahap1_lqr_diskret.mat'));
T2 = load(fullfile(dirHasil, 'tahap2_tracking_stengel.mat'));
M5 = load(fullfile(here, '..', '5. penyusunan Kalman filter', 'hasil', 'kalman_lqg.mat'));
Ad = T1.Ad; Bd = T1.Bd; Ts = T1.Ts; p = T1.p; C = eye(2); Gd = Bd;
fprintf('Masukan tahap 5: Rn = diag(%.3e, %.4f), Qn awal = %.4f V^2, kappa = %.4f, Qn lama = %.4f V^2\n', ...
    M5.RnDesain(1,1), M5.RnDesain(2,2), M5.Qn0, M5.kappa, M5.Qn);
sK  = log(T1.zK)/Ts;  sPI = log(T2.za)/Ts;
pk = max(abs(real([sK; sPI])));
fprintf('Kutub pengendali (setara s): LQR %s, PI LQ %s rad/s -> tercepat |Re| = %.1f rad/s\n', ...
    mat2str(sK.', 4), mat2str(sPI.', 4), pk);
fprintf('(desain lama: LQR kontinu -55,6 rad/s ganda)\n\n');

dirPRBS = fullfile(here, '..', '2. Identifikasi parameter (4 pengujian)', 'Pengujian 5 (PRBS)', '2. Data mentah', 'terkoreksi N1440');
fP = dir(fullfile(dirPRBS, 'uji5_prbs_*validasi.txt'));
val = cell(numel(fP), 1);
for j = 1:numel(fP)
    [t, u, y, m] = siapkan_prbs(fullfile(dirPRBS, fP(j).name), p, M5.kappa);
    val{j} = struct('u', u, 'y', y, 'm', m);
end
alfa = logspace(-4, 1, 26);
tab = zeros(numel(alfa), 5);
for a = 1:numel(alfa)
    Qn = alfa(a) * M5.Qn0;
    Md = hitung_kalman_d(Ad, Gd, C, Qn, M5.RnDesain);
    sE = log(eig((eye(2) - Md*C)*Ad))/Ts;
    rasio = min(abs(real(sE))) / pk;
    [Me, ~, ~, Ppe] = hitung_kalman_d(Ad, Gd, [1 0], Qn, M5.Renc);
    f = zeros(numel(val), 1);
    for j = 1:numel(val)
        v = val{j};
        oe = jalankan_estimator(Ad, Bd, [1 0], Me, Ppe, M5.Renc, v.u, v.y(:,1));
        f(j) = fit_persen(v.y(v.m,2), oe.xh(v.m,2));
    end
    tab(a,:) = [alfa(a), Qn, rasio, mean(f), min(abs(real(sE)))];
end
fprintf('%-9s %-10s %-10s %-12s %-12s\n', 'alfa', 'Qn (V^2)', 'rasio', 'fit_omega%', '|kutub est|');
fprintf('%-9.2e %-10.4g %-10.2f %-12.1f %-12.1f\n', tab.');
tulis_csv(fullfile(dirHasil, 'tahap3_penalaan_Qn.csv'), {'alfa','Qn_V2','rasio_kutub_est_per_kendali','fit_omega_encoder_saja_persen','kutub_est_lambat_rad_s'}, tab);
ok = find(tab(:,3) >= 2 & tab(:,3) <= 5);
[~, j] = max(tab(ok,4)); aB = ok(j);
Qn = tab(aB, 2);
[M, L, P, Pp] = hitung_kalman_d(Ad, Gd, C, Qn, M5.RnDesain);
zE = eig((eye(2) - M*C)*Ad);
fprintf('\nDIPILIH Qn = %.4f V^2 (alfa %.3g): kutub estimator %s (setara %s rad/s), %.1fx kutub pengendali\n', ...
    Qn, tab(aB,1), mat2str(zE.', 4), mat2str((log(zE)/Ts).', 4), tab(aB,3));
fprintf('   fit omega dari encoder saja %.1f %% (desain lama Qn %.4f)\n', tab(aB,4), M5.Qn);
fprintf('   Gain Kalman (bentuk current) M = [%.6f %.6f; %.6f %.6f]\n', M(1,1), M(1,2), M(2,1), M(2,2));
% prinsip pemisahan: kutub LQG = kutub (Ad - Bd K) U kutub (I - MC)Ad
Acl = [Ad, -Bd*T1.K; M*C*Ad, (eye(2) - M*C)*Ad - Bd*T1.K];   % state [x; xh], u = CF*r - K*xh
fprintf('   Cek pemisahan (skema LQG): eig sistem gabungan = %s\n', mat2str(sort(abs(eig(Acl))).', 5));
fprintf('                              |kutub LQR| U |kutub estimator| = %s\n', mat2str(sort(abs([T1.zK; zE])).', 5));
save(fullfile(dirHasil, 'tahap3_kalman.mat'), 'Ad', 'Bd', 'M', 'L', 'P', 'Pp', 'Qn', 'zE', 'tab');
diary off;
