%% Banding uji step di alat untuk tiga skema kendali posisi (0 -> 30 -> 90 -> 0 derajat)
%  LQG tanpa integrator (Uji6, ulang 19-12 tahan 8 s; run 18-12 tetap di Data mentah), LQG + integrator (Uji6A, 19-12), LQR tanpa Kalman (Uji6B, 19-12).
%  Metrik dari theta ENCODER. Jendela tiap step maks 8 s (6A ditahan 8 s, LQG/LQR ~4 s).
%  Kolom: OS, ts 2 %, galat 0,5 s setelah step, galat akhir (rata-rata 0,2 s terakhir dalam jendela),
%  std Vm transien (0,05-0,4 s), std Vm tunak (1-4 s).
%  Output: 3. Hasil/banding_tiga_skema_step_2026-12-19.csv dan _grafik.png
close all;
here = fileparts(mfilename('fullpath')); if isempty(here), here = pwd; end
addpath(fullfile(here, '..', '4. penyusunan LQR', 'fungsi'));   % kinerja.m
sk = {'LQG tanpa integrator', 'uji6_lqg_2026-12-19_run1_30deg_90deg_0deg_tahan8s.txt', [0 0 1];
      'LQG + integrator',     'uji6A_lqg_integrator_2026-12-19_run1_30deg_90deg_0deg_tahan8s.txt', [0.85 0.33 0.1];
      'LQR tanpa Kalman',     'uji6B_lqr_tanpa_kalman_2026-12-19_run1_30deg_90deg_0deg.txt', [0.2 0.6 0.2]};
Tw = 8;   % LQG/LQR run hanya ~4 s per step: galat akhir mereka = akhir data step itu
hasil = table();
figure('Position', [40 40 1400 800], 'Visible', 'off');
for s = 1:size(sk,1)
    d = readmatrix(fullfile(here, '2. Data mentah', sk{s,2}), 'FileType', 'text');
    t = d(:,1); r = d(:,2); V = d(:,3); te = d(:,6);
    ist = find(diff(r) ~= 0) + 1;
    for j = 1:numel(ist)
        a = ist(j); if j < numel(ist), b = ist(j+1)-1; else, b = numel(t); end
        k = a:b; k = k(t(k) - t(a) <= Tw); tt = t(k) - t(a);
        r0 = r(a-1); r1 = r(a); dr = r1 - r0;
        m = kinerja(tt, (te(k) - r0)*sign(dr), abs(dr), V(k));
        e05 = (r1 - te(k(find(tt >= 0.5, 1))))*180/pi;
        eAk = (r1 - mean(te(k(tt >= tt(end) - 0.2))))*180/pi;
        hasil = [hasil; table(sk(s,1), round(r0*180/pi), round(r1*180/pi), m.OS, m.ts, e05, eAk, tt(end), ...
            std(V(k(tt > 0.05 & tt < 0.4))), std(V(k(tt > 1))), ...
            'VariableNames', {'skema','dari_deg','ke_deg','OS_persen','ts_2persen_s','galat_0p5s_deg', ...
            'galat_akhir_deg','lama_step_s','std_Vm_transien_V','std_Vm_tunak_V'})]; %#ok<AGROW>
        subplot(2, 3, j); hold on;
        plot(tt, te(k)*180/pi, 'Color', sk{s,3});
        if s == size(sk,1), yline(r1*180/pi, 'k:'); end
        grid on; xlabel('t sejak step (s)'); ylabel('\theta encoder (°)');
        title(sprintf('Step %g° \\rightarrow %g°', round(r0*180/pi), round(r1*180/pi)));
        subplot(2, 3, 3 + j); hold on;
        plot(tt, V(k), 'Color', sk{s,3}); grid on; xlim([0 0.6]); ylim([-11 11]);
        xlabel('t sejak step (s)'); ylabel('V_m (V)');
    end
end
for j = 1:3
    subplot(2, 3, j);
    yl = [hasil.ke_deg(j) - 5, hasil.ke_deg(j) + 5]; ylim(yl); xlim([0 Tw]);
    if j == 1, legend(sk(:,1), 'Location', 'southeast'); end
end
sgtitle('Uji step di alat: tiga skema (atas: zoom \pm5° di sekitar setpoint, maks 8 s; bawah: V_m 0,6 s pertama)');
disp(hasil);
writetable(hasil, fullfile(here, '3. Hasil', 'banding_tiga_skema_step_2026-12-19.csv'));
saveas(gcf, fullfile(here, '3. Hasil', 'banding_tiga_skema_step_2026-12-19_grafik.png'));
