%% Olah uji gangguan (piringan digeser/ditahan tangan) untuk setpoint berapa pun.
% Dipakai untuk Uji6B LQR tanpa Kalman (19-12) dan pembanding LQG Uji6 run2 (18-12).
% Gangguan  : |theta_enc - setpoint| > 5 derajat, di luar 0,6 s setelah setpoint diubah,
%             digabung bila jeda < 0,5 s.
% Rilis     : sampel pertama setelah simpangan maksimum dengan |d theta/dt| > 150 derajat/s
%             (piringan dilepas, motor kembali). Bila tidak ada, dipakai titik simpangan maksimum.
% Pulih 1°  : waktu dari rilis sampai theta tetap dalam +-1 derajat dari posisi diam akhirnya.
% Pulih 5°  : waktu dari rilis sampai theta tetap dalam +-5 derajat dari setpoint.
% Posisi diam = rata-rata theta 0,3 s sebelum (gangguan berikutnya / perubahan setpoint) - 0,4 s, atau akhir data.
% Pakai: namaFile, tagHasil, judulSkema boleh diset sebelum run('olah_gangguan_umum.m').
if ~exist('namaFile','var'), namaFile = 'uji6B_lqr_tanpa_kalman_2026-12-19_run2_gangguan_setpoint30_90_0.txt'; end
if ~exist('tagHasil','var'), tagHasil = 'uji6B_2026-12-19_run2'; end
if ~exist('judulSkema','var'), judulSkema = 'LQR tanpa Kalman, tanpa integrator'; end
close all;
here = fileparts(mfilename('fullpath')); if isempty(here), here = pwd; end
d = readmatrix(fullfile(here, '2. Data mentah', namaFile), 'FileType', 'text');
t = d(:,1); r = d(:,2); V = d(:,3); w = d(:,5); te = d(:,6); th = d(:,7);
D = 180/pi; ted = te*D; rd = r*D; n = numel(t);
dte = gradient(ted, t);
dt = diff(t);
fprintf('%s: durasi %.1f s, %d iterasi, dt rata-rata %.3f ms, std %.3f, maks %.1f ms\n', ...
    namaFile, t(end), n, mean(dt)*1e3, std(dt)*1e3, max(dt)*1e3);

% waktu sejak setpoint terakhir diubah
ich = [1; find(diff(r) ~= 0) + 1];
tsp = zeros(n,1);
for k = 1:numel(ich)
    a = ich(k); if k < numel(ich), b = ich(k+1)-1; else, b = n; end
    tsp(a:b) = t(a:b) - t(a);
end
if numel(ich) == 1, tsp = t; end          % tidak pernah diubah: hitung dari awal
if ~exist('ambang','var'), ambang = 5; end   % derajat; naikkan bila galat tunak setelah step sudah > 5 derajat
aktif = abs(ted - rd) > ambang & tsp > 0.6 & t > 1.0;

ev = []; i = 1;
while i <= n
    if aktif(i)
        j = i; last = i;
        while j <= n && (aktif(j) || t(j) - t(last) < 0.5) && r(j) == r(i)
            if aktif(j), last = j; end
            j = j + 1;
        end
        ev(end+1,:) = [i, last]; %#ok<SAGROW>
        i = j;
    else
        i = i + 1;
    end
end

% koreksi manual setelah melihat grafik (nomor = urutan deteksi otomatis):
%   evGabung = [a b; ...] gabungkan deteksi b ke a (b masih bagian pemulihan a)
%   evBuang  = [..]       buang deteksi yang bukan gangguan tangan (mis. ekor respons step)
if exist('evGabung','var') && ~isempty(evGabung)
    for q = 1:size(evGabung,1), ev(evGabung(q,1),2) = ev(evGabung(q,2),2); end
else
    evGabung = zeros(0,2);
end
if ~exist('evBuang','var'), evBuang = []; end
ev(unique([evBuang(:); evGabung(:,2)]), :) = [];
fprintf('%d gangguan dipakai\n', size(ev,1));
hasil = table();
for k = 1:size(ev,1)
    a = ev(k,1); b = ev(k,2); seg = a:b; R = rd(a);
    [~, im] = max(abs(ted(seg) - R)); im = seg(im); smax = ted(im) - R;
    % batas akhir jendela: gangguan berikutnya / perubahan setpoint / akhir data
    nx = n;
    if k < size(ev,1), nx = min(nx, ev(k+1,1) - 1); end
    c = find(ich > b, 1); if ~isempty(c), nx = min(nx, ich(c) - 1); end
    irel = find(abs(dte(im:nx)) > 150, 1); if isempty(irel), irel = im; else, irel = im + irel - 1; end
    % gangguan berikutnya mulai didorong sebelum lewat 5 derajat: buang 0,4 s terakhir sebelum batas
    if nx < n || k < size(ev,1), nx = max(irel + 1, find(t <= t(nx) - 0.4, 1, 'last')); end
    akhir = find(t >= t(nx) - 0.3, 1):nx;
    fin = mean(ted(akhir));
    kk = irel:nx;
    bad1 = find(abs(ted(kk) - fin) >= 1, 1, 'last');
    if isempty(bad1), tp1 = 0; elseif bad1 == numel(kk), tp1 = NaN; else, tp1 = t(kk(bad1+1)) - t(irel); end
    bad5 = find(abs(ted(kk) - R) >= 5, 1, 'last');
    if isempty(bad5), tp5 = 0; elseif bad5 == numel(kk), tp5 = NaN; else, tp5 = t(kk(bad5+1)) - t(irel); end
    hasil = [hasil; table(k, R, t(a), t(irel), t(irel) - t(a), smax, max(abs(V(seg))), tp5, tp1, fin, fin - R, ...
        mean(V(akhir)), std(V(akhir)), mean(w(akhir)), ...
        'VariableNames', {'gangguan','setpoint_deg','t_mulai_s','t_rilis_s','lama_ditahan_s', ...
        'simpangan_maks_deg','Vm_maks_V','pulih_5deg_s','pulih_1deg_s','posisi_diam_deg','galat_sisa_deg', ...
        'Vm_diam_V','std_Vm_diam_V','omega_tacho_diam_rad_s'})]; %#ok<AGROW>
end
disp(hasil);
writetable(hasil, fullfile(here, '3. Hasil', [tagHasil '_gangguan_metrik.csv']));

% grafik keseluruhan
figure('Position', [40 40 1100 850], 'Visible', 'off');
ax(1) = subplot(3,1,1);
plot(t, ted, 'b', t, rd, 'k:'); grid on; ylabel('\theta (derajat)'); legend('encoder', 'setpoint', 'Location', 'best');
title(sprintf('Uji gangguan %s: piringan digeser tangan (area kuning)', judulSkema));
ax(2) = subplot(3,1,2); plot(t, V, 'b'); grid on; ylabel('V_m (V)'); ylim([-11 11]);
ax(3) = subplot(3,1,3); plot(t, w, 'Color', [0.4 0.4 0.4]); grid on; ylabel('\omega tacho (rad/s)'); xlabel('t (s)');
for s = 1:3
    yl = ylim(ax(s));
    for k = 1:size(ev,1)
        patch(ax(s), [t(ev(k,1)) t(ev(k,2)) t(ev(k,2)) t(ev(k,1))], [yl(1) yl(1) yl(2) yl(2)], ...
            [1 0.9 0.4], 'FaceAlpha', 0.3, 'EdgeColor', 'none', 'HandleVisibility', 'off');
        if s == 1, text(ax(s), t(ev(k,1)), yl(2), sprintf(' G%d', k), 'VerticalAlignment', 'top', 'FontWeight', 'bold'); end
    end
    ylim(ax(s), yl); uistack(findobj(ax(s), 'Type', 'line'), 'top');
end
linkaxes(ax, 'x'); xlim([0 t(end)]);
saveas(gcf, fullfile(here, '3. Hasil', [tagHasil '_grafik_gangguan.png']));

% zoom tiap gangguan
if ~isempty(ev)
    nr = ceil(size(ev,1)/3);
    figure('Position', [60 40 1300 330*nr+60], 'Visible', 'off');
    for k = 1:size(ev,1)
        subplot(nr, 3, k);
        k0 = find(t >= t(ev(k,1)) - 0.3, 1); k1 = find(t <= t(ev(k,2)) + 1.0, 1, 'last'); kk = k0:k1;
        yyaxis left; plot(t(kk), ted(kk), 'b-', t(kk), rd(kk), 'k:'); ylabel('\theta (°)');
        yyaxis right; plot(t(kk), V(kk), 'Color', [0.2 0.6 0.2]); ylabel('V_m (V)'); ylim([-11 11]);
        grid on; xlabel('t (s)');
        title(sprintf('G%d (sp %g°): simp %.0f°, pulih1° %.2f s, sisa %.1f°', k, hasil.setpoint_deg(k), ...
            hasil.simpangan_maks_deg(k), hasil.pulih_1deg_s(k), hasil.galat_sisa_deg(k)));
    end
    saveas(gcf, fullfile(here, '3. Hasil', [tagHasil '_gangguan_zoom.png']));
end
