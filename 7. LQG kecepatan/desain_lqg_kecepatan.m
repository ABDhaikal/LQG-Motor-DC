%% 7. LQG REFERENSI KECEPATAN - motor DC QNET
% Langkah:
%   1. Model orde-1 kecepatan dari tahap 3: dw/dt = a*w + b*u (a = A(2,2), b = B(2))
%   2. Augmentasi integral galat z' = w - r  (LQI) -> galat tunak nol walau ada gesekan
%   3. Bobot Bryson Q = diag(1/eMax^2, 1/zMax^2), R = 1/Vmax^2; grid eMax x zMax dibandingkan
%   4. Kalman filter skalar, pengukuran tacho saja (Rn dari Uji 1, Qn dari residu PRBS tahap 5),
%      Qn ditala: kutub estimator >= 1,5x kutub kendali tercepat, di dalamnya NIS terdekat ke 1 pada PRBS validasi;
%      Rn tacho dari Uji 2 saat berputar (riak komutasi), bukan Uji 1
%   5. Simulasi plant nonlinier (gesekan Coulomb + statis, saturasi 10 V, noise tacho, ZOH 5 ms)
%      dengan referensi bertingkat; bandingkan LQG (Kalman) vs umpan balik tacho mentah
% Hukum kendali: e = w_hat - r,  V = -K1*e - Ki*z,  z += e*Ts (anti-windup)

clear; clc; close all;
here = fileparts(mfilename('fullpath')); if isempty(here), here = pwd; end
addpath(fullfile(here, 'fungsi'));
addpath(fullfile(here, '..', '3. penyusunan state space', 'fungsi'));   % baca_data, input_efektif
addpath(fullfile(here, '..', '4. penyusunan LQR', 'fungsi'));           % hitung_lqr, kinerja
addpath(fullfile(here, '..', '5. penyusunan Kalman filter', 'fungsi')); % diskretisasi, hitung_kalman_d
dirHasil = fullfile(here, 'hasil desain');
if ~exist(dirHasil, 'dir'), mkdir(dirHasil); end
fLog = fullfile(dirHasil, 'log_desain_lqg_kecepatan.txt'); if exist(fLog, 'file'), delete(fLog); end
diary(fLog); diary on;

%% 1. MODEL
M3 = load(fullfile(here, '..', '3. penyusunan state space', 'hasil', 'model_state_space.mat'));
M5 = load(fullfile(here, '..', '5. penyusunan Kalman filter', 'hasil', 'kalman_lqg.mat'));
a = M3.A(2,2); b = M3.B(2); p = M5.p;
Ts = 0.005; Vmax = 10; Vc = M5.Vc; Rt = M5.Rt; Qn0 = M5.Qn0;
fprintf('Model kecepatan: dw/dt = %.4f*w + %.3f*u  (tau = %.4f s, gain DC = %.2f rad/s/V)\n', a, b, -1/a, -b/a);
[Ad, Bd] = diskretisasi(a, b, Ts);
fprintf('Diskret Ts = %g s: w(k+1) = %.6f*w(k) + %.6f*u(k)\n\n', Ts, Ad, Bd);

%% 2. NOISE TACHO SAAT BERPUTAR
% Uji 1 (rotor ditahan) memberi noise saat diam. Untuk kendali kecepatan motor berputar,
% dan tacho punya riak komutasi ~3 rad/s. Rn diambil dari segmen Vm konstan Uji 2 (|w| > 20 rad/s).
f2 = dir(fullfile(here, '..', '2. Identifikasi parameter (4 pengujian)', 'Pengujian 2', '2. Data mentah', 'uji2_data_*.txt'));
vv = []; nn = [];
for k = 1:numel(f2)
    d = baca_data(fullfile(f2(k).folder, f2(k).name)); V2 = d(:,2); w2 = d(:,4);
    [~, ~, ic] = unique(round(V2*100)/100);
    for g = 1:max(ic)
        id = find(ic == g); if numel(id) < 400, continue; end
        id = id(200:end); if abs(mean(w2(id))) < 20, continue; end
        vv(end+1) = var(w2(id)); nn(end+1) = numel(id); %#ok<AGROW>
    end
end
RtPutar = sum((nn-1).*vv)/sum(nn-1);
fprintf('Noise tacho: diam (Uji 1) std %.3f rad/s, berputar (Uji 2, %d segmen) std %.3f rad/s -> Rn = %.3f (rad/s)^2\n\n', ...
    sqrt(Rt), numel(vv), sqrt(RtPutar), RtPutar);
Rt = RtPutar;

%% 3. LQI (BRYSON) + KALMAN PER PILIHAN, DIUJI DENGAN NOISE
Aa = [a 0; 1 0]; Ba = [b; 0];
fprintf('Keterkendalian [Ba Aa*Ba]: rank %d\n', rank([Ba Aa*Ba]));
% grid bobot: eMax (galat kecepatan, rad/s) x zMax (integral galat, rad)
[EE, ZZ] = meshgrid([20 50 100], [2 1 0.5 0.2]);
eMax = EE(:).'; zMax = ZZ(:).';
Rw = 1/Vmax^2;
tRef = [0 0.2 1.2 2.2 3.2];  rRef = [0 50 100 30 -50];   % profil referensi (rad/s)
Tsim = 4.2;
dirPRBS = fullfile(here, '..', '2. Identifikasi parameter (4 pengujian)', 'Pengujian 5 (PRBS)', '2. Data mentah', 'terkoreksi N1440');
fP = dir(fullfile(dirPRBS, 'uji5_prbs_*.txt')); fP = fullfile(dirPRBS, sort({fP.name}));
fP = fP(~contains(fP, 'estimasi'));
val = cell(numel(fP), 1);
for jf = 1:numel(fP)
    d = baca_data(fP{jf}); t = d(:,1); Vm = d(:,2);
    i0 = find(abs(Vm) > 0, 1); y = d(:,4) - mean(d(1:i0-1,4));
    val{jf} = struct('y', y, 'u', input_efektif(Vm, y, p.Tc, p.R, p.Kt), ...
        'm', t > 1.3 & t < t(find(abs(Vm) > 0, 1, 'last')));
end
alfa = logspace(-3, 1, 17);
s = struct('Ad', Ad, 'Bd', Bd, 'Rt', Rt, 'Vc', Vc, 'seed', 1, 'mode', 'lqg', 'M', 0);
tab = table(); simK = cell(numel(zMax),1); tabK = cell(numel(zMax),1);
for k = 1:numel(zMax)
    Ka = hitung_lqr(Aa, Ba, diag([1/eMax(k)^2, 1/zMax(k)^2]), Rw);
    c = struct('K1', Ka(1), 'Ki', Ka(2));
    polK = eig(Aa - Ba*Ka); pk = max(abs(real(polK)));
    [M, rr, nisK, tabK{k}] = tala_kalman(Ad, Bd, Rt, Qn0, alfa, val, pk, Ts);
    s.M = M;
    o = simulasi_kecepatan(c, p, tRef, rRef, Tsim, Ts, Vmax, s);
    m = metrik_step(o, tRef, rRef);
    simK{k} = o;
    tab = [tab; table(k, eMax(k), zMax(k), Ka(1), Ka(2), max(real(polK)), min(real(polK)), M, rr, nisK, ...
        mean(m.OS), max(m.ts), max(abs(m.ess)), mean(m.stdV), ...
        'VariableNames', {'opsi','eMax_rad_s','zMax_rad','K1','Ki','kutub_lambat','kutub_cepat','M_kalman','rasio_est', ...
        'NIS','OS_rata_persen','ts_maks_s','ess_maks_rad_s','std_V_tunak'})]; %#ok<AGROW>
end
disp('Pilihan bobot LQI + Kalman (plant nonlinier, noise tacho berputar):'); disp(tab);
ok = find(tab.OS_rata_persen < 10 & tab.std_V_tunak < 0.5 & ~isnan(tab.ts_maks_s));
if isempty(ok), [~, pilih] = min(tab.std_V_tunak); else, [~, j] = min(tab.ts_maks_s(ok)); pilih = ok(j); end
K1 = tab.K1(pilih); Ki = tab.Ki(pilih); M = tab.M_kalman(pilih); c = struct('K1', K1, 'Ki', Ki);
tabK = tabK{pilih}; Qn = tabK.Qn_V2(find(tabK.M == M, 1));
polK = eig(Aa - Ba*[K1 Ki]);
fprintf('Dipilih opsi %d (eMax = %g rad/s, zMax = %.2f rad): K1 = %.4f V/(rad/s), Ki = %.4f V/rad, kutub %s\n', ...
    pilih, eMax(pilih), zMax(pilih), K1, Ki, mat2str(polK.', 4));
fprintf('Kalman: Qn = %.4f V^2, M = %.4f, kutub estimator %.1f rad/s (%.1fx kutub kendali)\n\n', ...
    Qn, M, log((1 - M)*Ad)/Ts, tab.rasio_est(pilih));

%% 5. SIMULASI DENGAN NOISE: LQG vs TACHO MENTAH (gain sama)
s.M = M; s.mode = 'lqg';  oL = simulasi_kecepatan(c, p, tRef, rRef, Tsim, Ts, Vmax, s);
s.mode = 'mentah';        oM = simulasi_kecepatan(c, p, tRef, rRef, Tsim, Ts, Vmax, s);
mL = metrik_step(oL, tRef, rRef); mM = metrik_step(oM, tRef, rRef);
hasilSim = table(repmat(["LQG (Kalman)"; "Tacho mentah"], numel(rRef)-1, 1), ...
    reshape([rRef(1:end-1); rRef(1:end-1)], [], 1), reshape([rRef(2:end); rRef(2:end)], [], 1), ...
    reshape([mL.OS; mM.OS], [], 1), reshape([mL.tr; mM.tr], [], 1), reshape([mL.ts; mM.ts], [], 1), ...
    reshape([mL.ess; mM.ess], [], 1), reshape([mL.stdV; mM.stdV], [], 1), ...
    'VariableNames', {'umpan_balik','dari_rad_s','ke_rad_s','OS_persen','tr_s','ts_s','ess_rad_s','std_V_tunak'});
disp('Simulasi dengan noise tacho (opsi terpilih):'); disp(hasilSim);

%% GRAFIK
figure('Position', [40 40 1000 700]);
subplot(2,1,1); hold on;
for k = 1:numel(zMax), plot(simK{k}.t, movmean(simK{k}.w, 200), 'DisplayName', sprintf('e_{max} %g, z_{max} %.1f', eMax(k), zMax(k))); end
plot(simK{1}.t, simK{1}.r, 'k:', 'DisplayName', 'referensi'); grid on; ylabel('\omega (rad/s)');
legend('Location', 'best'); title('Pilihan bobot LQI + Kalman (plant nonlinier, noise tacho)');
subplot(2,1,2); hold on;
for k = 1:numel(zMax), plot(simK{k}.t, simK{k}.V); end
grid on; ylabel('V_m (V)'); xlabel('t (s)');
saveas(gcf, fullfile(dirHasil, 'grafik_pilihan_bobot.png'));

figure('Position', [60 40 1000 800]);
subplot(3,1,1); plot(oM.t, oM.w, 'Color', [0.6 0.6 0.6]); hold on; plot(oL.t, oL.w, 'b'); plot(oL.t, oL.r, 'k:');
grid on; ylabel('\omega (rad/s)'); legend('tacho mentah', 'LQG (Kalman)', 'referensi', 'Location', 'best');
title(sprintf('LQI kecepatan K1 = %.3f, Ki = %.2f, Kalman M = %.3f (noise tacho std %.2f rad/s)', K1, Ki, M, sqrt(Rt)));
subplot(3,1,2); plot(oM.t, oM.V, 'Color', [0.6 0.6 0.6]); hold on; plot(oL.t, oL.V, 'b'); grid on; ylabel('V_m (V)');
subplot(3,1,3); plot(oL.t, oL.y, 'Color', [0.75 0.75 0.75]); hold on; plot(oL.t, oL.w, 'k'); plot(oL.t, oL.wh, 'r');
grid on; ylabel('\omega (rad/s)'); xlabel('t (s)'); legend('tacho bernoise', '\omega sejati', '\omega estimasi');
saveas(gcf, fullfile(dirHasil, 'grafik_simulasi_lqg_kecepatan.png'));

%% SIMPAN
writetable(tab, fullfile(dirHasil, 'pilihan_bobot_lqi.csv'));
writetable(tabK, fullfile(dirHasil, 'penalaan_Qn_tacho_opsi_terpilih.csv'));
writetable(hasilSim, fullfile(dirHasil, 'simulasi_lqg_kecepatan.csv'));
save(fullfile(dirHasil, 'gain_lqg_kecepatan.mat'), 'K1', 'Ki', 'M', 'Qn', 'Rt', 'tab', 'Ad', 'Bd', 'a', 'b', 'Ts', 'Vmax', 'Vc', 'zMax', 'eMax', 'pilih');
fprintf('\nPersamaan untuk VI LabVIEW (tiap Ts = %g s):\n', Ts);
fprintf('  w_tach = tacho - offset_diam\n');
fprintf('  prediksi : w_p = %.6f*w + %.6f*u_prev\n', Ad, Bd);
fprintf('  koreksi  : w   = w_p + %.6f*(w_tach - w_p)\n', M);
fprintf('  kendali  : e = w - r;  V = -(%.5f*e + %.5f*z), saturasi +/-%g V\n', K1, Ki, Vmax);
fprintf('  integral : z = z + e*%g  (lewati bila V saturasi dan tanda e berlawanan dengan V)\n', Ts);
fprintf('  u_prev   = V - %.3f*sign(w)*(|w| > 5)\n', Vc);
diary off;

%% ------------------------------------------------------------------------
function [M, rasioPilih, nisPilih, tabK] = tala_kalman(Ad, Bd, Rt, Qn0, alfa, val, pk, Ts)
% Qn = alfa*Qn0: syarat kutub estimator >= 1,5x kutub kendali tercepat, di dalamnya NIS terdekat ke 1
    nis = zeros(numel(alfa),1); rasio = nis; Mg = nis;
    for i = 1:numel(alfa)
        [Mi, ~, ~, Ppi] = hitung_kalman_d(Ad, Bd, 1, alfa(i)*Qn0, Rt);
        Mg(i) = Mi; rasio(i) = abs(log((1 - Mi)*Ad)/Ts) / pk;
        S = Ppi + Rt; v = [];
        for jf = 1:numel(val)
            y = val{jf}.y; u = val{jf}.u; wh = 0; e = zeros(size(y));
            for k = 1:numel(y)
                if k > 1, wh = Ad*wh + Bd*u(k-1); end
                e(k) = y(k) - wh; wh = wh + Mi*e(k);
            end
            v = [v; e(val{jf}.m).^2 / S]; %#ok<AGROW>
        end
        nis(i) = mean(v);
    end
    tabK = table(alfa.', alfa.'*Qn0, Mg, rasio, nis, 'VariableNames', {'alfa','Qn_V2','M','rasio_kutub_est_per_kendali','NIS'});
    okK = find(rasio >= 1.5);              % estimator tidak lebih lambat dari 1,5x kutub kendali tercepat
    if isempty(okK), [~, okK] = max(rasio); end
    [~, j] = min(abs(log(nis(okK)))); iK = okK(j);
    M = Mg(iK); rasioPilih = rasio(iK); nisPilih = nis(iK);
end

function m = metrik_step(o, tRef, rRef)
% Metrik tiap perubahan referensi (w dirata-rata 20 ms): OS (%), tr 10-90 (s), ts pita 5 % (s), galat tunak, std V tunak.
    n = numel(rRef) - 1;
    m.OS = nan(1,n); m.tr = m.OS; m.ts = m.OS; m.ess = m.OS; m.stdV = m.OS;
    for k = 1:n
        t0 = tRef(k+1); if k < n, t1 = tRef(k+2); else, t1 = o.t(end); end
        id = o.t >= t0 & o.t < t1; tt = o.t(id) - t0;
        r0 = rRef(k); r1 = rRef(k+1); dr = r1 - r0;
        y = (o.w(id) - r0) / dr;                % ternormalisasi 0 -> 1
        ys = movmean(y, 200);                   % rata-rata 20 ms (abaikan riak noise)
        km = kinerja(tt, ys, 1, o.V(id));
        m.OS(k) = km.OS; m.tr(k) = km.tr;
        luar = find(abs(ys - 1) > 0.05, 1, 'last');      % waktu tunak pita 5 %
        if isempty(luar), m.ts(k) = 0; elseif luar == numel(ys), m.ts(k) = NaN; else, m.ts(k) = tt(luar+1); end
        ak = tt > tt(end) - 0.2;
        w = o.w(id);
        m.ess(k) = r1 - mean(w(ak));
        v = o.V(id); m.stdV(k) = std(v(ak));
    end
end
