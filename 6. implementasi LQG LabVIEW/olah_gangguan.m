%% Olah uji gangguan (piringan digeser tangan): grafik + metrik tiap gangguan. Metrik tabel mengasumsikan setpoint 0;
%  untuk run 18-12 (setpoint 90) metrik dihitung olah_gangguan_2026_12_18.py
if ~exist('namaFile','var'), namaFile = 'uji6_lqg_2026-12-18_run2_gangguan_setpoint90.txt'; end
if ~exist('tagHasil','var'), tagHasil = 'uji6_2026-12-18_run2'; end
clc; close all;
here = fileparts(mfilename('fullpath')); if isempty(here), here = pwd; end
f = fullfile(here, '2. Data mentah', namaFile);
d = readmatrix(f, 'FileType', 'text');
t = d(:,1); r = d(:,2); V = d(:,3); w = d(:,5); te = d(:,6); th = d(:,7); wh = d(:,8);
dt = diff(t);
fprintf('Durasi %.1f s, %d iterasi, dt rata-rata %.3f ms (t<8 s: %.3f ms, t>14 s: %.3f ms)\n', t(end), numel(t), ...
    mean(dt)*1e3, mean(dt(t(2:end) < 8))*1e3, mean(dt(t(2:end) > 14))*1e3);
% deteksi gangguan: |theta| > 5 derajat ATAU |omega tacho| > 8 rad/s, digabung bila jeda < 0,5 s
aktif = (abs(te - r) > 5*pi/180) | (abs(w) > 8);
aktif(t < 1) = false;
ev = []; i = 1; n = numel(t);
while i <= n
    if aktif(i)
        j = i; last = i;
        while j <= n && (aktif(j) || t(j) - t(last) < 0.5)
            if aktif(j), last = j; end
            j = j + 1;
        end
        ev(end+1,:) = [i, last]; %#ok<SAGROW>
        i = j;
    else
        i = i + 1;
    end
end
hasil = table();
for k = 1:size(ev,1)
    a = ev(k,1); b = ev(k,2); seg = a:b;
    [~, im] = max(abs(te(seg))); im = seg(im);
    % pulih: setelah simpangan maksimum, pertama kali |theta| < 5 derajat dan bertahan 0,2 s
    ip = NaN;
    for j = im:n
        jj = j:min(n, j + 40);
        if all(abs(te(jj)) < 5*pi/180), ip = j; break; end
    end
    if isnan(ip), tp = NaN; else, tp = t(ip) - t(im); end
    if k < size(ev,1), nx = ev(k+1,1) - 1; else, nx = n; end
    akhir = find(t >= t(nx) - 0.3, 1):nx;              % 0,3 s sebelum gangguan berikutnya / akhir data
    hasil = [hasil; table(k, t(a), t(b), te(im)*180/pi, max(abs(w(seg))), max(abs(V(seg))), tp, mean(te(akhir))*180/pi, ...
        'VariableNames', {'gangguan','t_mulai_s','t_akhir_s','simpangan_maks_deg','omega_maks_rad_s', ...
        'Vm_maks_V','waktu_pulih_s','posisi_diam_setelah_deg'})]; %#ok<AGROW>
end
disp(hasil);
if r(end) == 0, writetable(hasil, fullfile(here, '3. Hasil', [tagHasil '_gangguan_metrik.csv'])); end   % setpoint ~= 0: pakai olah_gangguan_2026_12_18.py

figure('Position', [40 40 1100 850]);
ax(1) = subplot(3,1,1);
plot(t, te*180/pi, 'b', t, th*180/pi, 'r--', t, r*180/pi, 'k:'); grid on; hold on;
ylabel('\theta (derajat)'); legend('encoder', 'estimasi Kalman', 'setpoint', 'Location', 'best');
title(sprintf('Uji gangguan LQG, setpoint %g°: piringan digeser tangan (area kuning)', round(r(end)*180/pi)));
ax(2) = subplot(3,1,2);
plot(t, V, 'b'); grid on; ylabel('V_m (V)'); ylim([-11 11]);
ax(3) = subplot(3,1,3);
plot(t, w, 'Color', [0.6 0.6 0.6]); hold on; plot(t, wh, 'r'); grid on;
ylabel('\omega (rad/s)'); xlabel('t (s)'); legend('tacho', 'estimasi Kalman', 'Location', 'best');
for s = 1:3
    yl = ylim(ax(s));
    for k = 1:size(ev,1)
        patch(ax(s), [t(ev(k,1)) t(ev(k,2)) t(ev(k,2)) t(ev(k,1))], [yl(1) yl(1) yl(2) yl(2)], ...
            [1 0.9 0.4], 'FaceAlpha', 0.3, 'EdgeColor', 'none', 'HandleVisibility', 'off');
        if s == 1
            text(ax(s), t(ev(k,1)), yl(2), sprintf(' G%d', k), 'VerticalAlignment', 'top', 'FontWeight', 'bold');
        end
    end
    ylim(ax(s), yl); uistack(findobj(ax(s), 'Type', 'line'), 'top');
end
linkaxes(ax, 'x'); xlim([0 t(end)]);
saveas(gcf, fullfile(here, '3. Hasil', [tagHasil '_grafik_gangguan.png']));

% zoom tiap gangguan
if ~isempty(ev)
    figure('Position', [60 40 1200 300*ceil(size(ev,1)/3)+100]);
    for k = 1:size(ev,1)
        subplot(ceil(size(ev,1)/3), 3, k);
        k0 = find(t >= t(ev(k,1)) - 0.3, 1); k1 = find(t <= t(ev(k,2)) + 1.0, 1, 'last'); kk = k0:k1;
        yyaxis left; plot(t(kk), te(kk)*180/pi, 'b-', t(kk), th(kk)*180/pi, 'r--'); ylabel('\theta (°)');
        yyaxis right; plot(t(kk), V(kk), 'Color', [0.2 0.6 0.2]); ylabel('V_m (V)');
        grid on; xlabel('t (s)');
        title(sprintf('G%d: simpangan %.1f°, pulih %.2f s', k, hasil.simpangan_maks_deg(k), hasil.waktu_pulih_s(k)));
    end
    saveas(gcf, fullfile(here, '3. Hasil', [tagHasil '_gangguan_zoom.png']));
end
