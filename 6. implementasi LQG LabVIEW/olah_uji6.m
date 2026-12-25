%% Olah data uji LQG (langkah 6): metrik tiap step setpoint dan jitter loop
if ~exist('namaFile','var'), namaFile = 'uji6_lqg_2026-12-18_run1_30deg_90deg_0deg.txt'; end
if ~exist('tagHasil','var'), tagHasil = 'uji6_2026-12-18_run1'; end
clc; close all;
here = fileparts(mfilename('fullpath')); if isempty(here), here = pwd; end
addpath(fullfile(here, '..', '4. penyusunan LQR', 'fungsi'));   % kinerja.m
f = fullfile(here, '2. Data mentah', namaFile);
d = readmatrix(f, 'FileType', 'text');
t = d(:,1); r = d(:,2); V = d(:,3); w = d(:,5); te = d(:,6); th = d(:,7); wh = d(:,8);
dt = diff(t);
fprintf('Loop: %d iterasi, dt rata-rata %.3f ms, std %.3f ms, min %.1f, maks %.1f ms (log resolusi 1 ms)\n', ...
    numel(t), mean(dt)*1e3, std(dt)*1e3, min(dt)*1e3, max(dt)*1e3);
ist = find(diff(r) ~= 0) + 1;
hasil = table();
figure('Position', [50 50 1000 750]);
for s = 1:numel(ist)
    a = ist(s); if s < numel(ist), b = ist(s+1)-1; else, b = numel(t); end
    r0 = r(a-1); r1 = r(a); k = a:b; tt = t(k) - t(a);
    y = (te(k) - r0); dr = r1 - r0;            % respons relatif step
    m = kinerja(tt, y*sign(dr), abs(dr), V(k));   % step turun dibalik supaya metrik benar
    eTun = r1 - mean(te(b-min(200,b-a):b));
    hasil = [hasil; table(r0*180/pi, r1*180/pi, m.OS, m.tr, m.ts, eTun, eTun*180/pi, m.umax, mean(V(b-200:b)), ...
        'VariableNames', {'dari_deg','ke_deg','OS_persen','tr_s','ts_2persen_s','galat_tunak_rad','galat_tunak_deg','umax_V','Vm_tunak_V'})]; %#ok<AGROW>
    subplot(2, numel(ist), s);
    plot(tt, te(k)*180/pi, 'b', tt, th(k)*180/pi, 'r--', tt, r(k)*180/pi, 'k:'); xlim([0 0.5]); grid on;
    title(sprintf('Step %g° \\rightarrow %g°', r0*180/pi, r1*180/pi)); ylabel('\theta (derajat)');
    legend('encoder', 'estimasi', 'setpoint', 'Location', 'southeast');
    subplot(2, numel(ist), numel(ist)+s);
    plot(tt, V(k), 'b'); hold on; plot(tt, w(k)/20, 'Color', [0.6 0.6 0.6]); xlim([0 0.5]); grid on;
    ylabel('V_m (V), \omega/20'); xlabel('t sejak step (s)'); legend('V_m', '\omega tacho / 20');
end
disp(hasil);
writetable(hasil, fullfile(here, '3. Hasil', [tagHasil '_metrik.csv']));
saveas(gcf, fullfile(here, '3. Hasil', [tagHasil '_grafik_step.png']));
