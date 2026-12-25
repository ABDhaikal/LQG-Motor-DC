%% Olah data uji LQG kecepatan di alat: metrik tiap perubahan setpoint + grafik
if ~exist('namaFile','var'), namaFile = 'uji7_lqg_kecepatan_2026-12-18_run1_50_100_30_-50.txt'; end
if ~exist('tagHasil','var'), tagHasil = 'uji7_2026-12-18_run1'; end
clc; close all;
here = fileparts(mfilename('fullpath')); if isempty(here), here = pwd; end
addpath(fullfile(here, '..', '4. penyusunan LQR', 'fungsi'));   % kinerja.m
f = fullfile(here, '2. Data mentah', namaFile);
d = readmatrix(f, 'FileType', 'text');
t = d(:,1); r = d(:,2); V = d(:,3); w = d(:,5); wh = d(:,7); z = d(:,8);
dt = diff(t);
fprintf('Loop: %d iterasi, dt rata-rata %.3f ms, std %.3f ms\n', numel(t), mean(dt)*1e3, std(dt)*1e3);
ist = find(diff(r) ~= 0) + 1;
hasil = table();
for s = 1:numel(ist)
    a = ist(s); if s < numel(ist), b = ist(s+1) - 1; else, b = numel(t); end
    k = a:b; tt = t(k) - t(a); r0 = r(a-1); r1 = r(a);
    ys = movmean((w(k) - r0)/(r1 - r0), 10);       % rata-rata ~50 ms (riak tacho std ~3 rad/s)
    km = kinerja(tt, ys, 1, V(k));
    luar = find(abs(ys - 1) > 0.05, 1, 'last');
    if isempty(luar), ts = 0; elseif luar == numel(ys), ts = NaN; else, ts = tt(luar+1); end
    ak = tt > tt(end) - 1;                           % 1 detik terakhir segmen
    hasil = [hasil; table(r0, r1, km.OS, km.tr, ts, r1 - mean(w(k(ak))), std(w(k(ak))), std(wh(k(ak))), ...
        std(V(k(ak))), mean(V(k(ak))), 'VariableNames', {'dari_rad_s','ke_rad_s','OS_persen','tr_s', ...
        'ts_5persen_s','galat_tunak_rad_s','std_w_tacho','std_w_estimasi','std_V','V_rata'})]; %#ok<AGROW>
end
disp(hasil);
writetable(hasil, fullfile(here, '3. Hasil', [tagHasil '_metrik.csv']));

figure('Position', [40 40 1100 850]);
subplot(3,1,1); plot(t, w, 'Color', [0.65 0.65 0.65]); hold on; plot(t, wh, 'b'); plot(t, r, 'k--');
grid on; ylabel('\omega (rad/s)'); legend('tacho', 'estimasi Kalman', 'setpoint', 'Location', 'best');
title('Uji LQG kecepatan di alat (LQI K1 = 0,2450, Ki = 5, Kalman M = 0,3353; gain 17-12)');
subplot(3,1,2); plot(t, V, 'b'); grid on; ylabel('V_m (V)'); ylim([-11 11]);
subplot(3,1,3); plot(t, z, 'm'); grid on; ylabel('integral galat z (rad)'); xlabel('t (s)');
saveas(gcf, fullfile(here, '3. Hasil', [tagHasil '_grafik.png']));

figure('Position', [60 60 1200 600]);
for s = 1:numel(ist)
    a = ist(s); k = find(t >= t(a) - 0.1 & t <= t(a) + 0.6);
    subplot(2, numel(ist), s); plot(t(k) - t(a), w(k), 'Color', [0.65 0.65 0.65]); hold on;
    plot(t(k) - t(a), wh(k), 'b'); plot(t(k) - t(a), r(k), 'k--'); grid on;
    title(sprintf('%g \\rightarrow %g rad/s', r(a-1), r(a))); if s == 1, ylabel('\omega (rad/s)'); end
    subplot(2, numel(ist), numel(ist) + s); plot(t(k) - t(a), V(k), 'b'); grid on; xlabel('t sejak step (s)');
    if s == 1, ylabel('V_m (V)'); end
end
saveas(gcf, fullfile(here, '3. Hasil', [tagHasil '_zoom_step.png']));
