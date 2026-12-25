%% TAHAP 6 - OLAH DATA UJI ALAT (perbaikan tracking 21-12-2026)
% Mengolah log VI baru (Uji6B_LQR_tracking, Uji6_LQG_tracking, Uji6A_LQG_PI_tracking) untuk
% 6 skenario x beberapa run, lalu membandingkannya dengan simulasi tahap 4.
%
% Simpan log di folder "2. Data mentah" (di dalam folder ini) dengan nama:
%     uji9_th05_<skema>_<jenis>_run<N>.txt   (desain thetamax 0,5; log uji8_ pi/2 ada di '0. arsip (tidak dipresentasikan)')
%   skema : LQR | LQG | LQGPI          jenis : step | gangguan
%   contoh: uji9_th05_LQGPI_gangguan_run2.txt
%   CATATAN 24-12: simulasi tahap 4 di hasil/ masih desain pi/2, jadi kolom *_sim hanya pembanding kasar.
%   Grafik/ringkasan yang dipakai di slide dibuat oleh hasil/olah_step_th05.py, olah_gangguan_th05.py, olah_tangan_th05.py.
% Format log (9 kolom, sama dengan VI 19-12, kecuali kolom 9):
%   t, r (rad), Vm (V), arus, omega tacho, theta encoder, theta estimasi, omega estimasi, Vg (V)
%
% Step     : profil 0 -> 30 -> 90 -> 0 derajat, tahan 8 s tiap step.
%            Metrik per step: OS (%), waktu sampai tetap dalam pita 1 derajat (s), galat akhir
%            (rata-rata 0,2 s terakhir, derajat), |Vm| maks (V), std Vm 1 s terakhir (V).
% Gangguan : setpoint 90 derajat, kontrol "Gangguan (V)" = +3 V +-1 s, lalu 0, lalu -3 V +-1 s.
%            Pulsa dideteksi dari kolom 9 (|Vg| > 0,1 V). Metrik per pulsa: simpangan maks dari
%            setpoint (derajat), waktu pulih ke pita 1 derajat setelah Vg dilepas (s), galat akhir
%            (derajat, sebelum pulsa berikutnya / akhir data), std Vm 0,5 s terakhir (V).
%            Definisi sama dengan fungsi/metrik_gangguan.m pada simulasi.
% Output   : hasil/tahap6_metrik_per_run.csv, hasil/tahap6_ringkasan_vs_simulasi.csv,
%            hasil/tahap6_<skema>_<jenis>.png
% Jalan di MATLAB dan Octave.

clear; clc; close all;
here = fileparts(mfilename('fullpath')); if isempty(here), here = pwd; end
addpath(fullfile(here, 'fungsi'));
dirData = fullfile(here, '2. Data mentah'); dirHasil = fullfile(here, 'hasil');
if ~exist(dirData, 'dir'), mkdir(dirData); end
D = 180/pi;
skemaKode = {'LQR', 'LQG', 'LQGPI'}; skemaNama = {'LQR', 'LQG', 'LQG + integrator'};
jenisKode = {'step', 'gangguan'};
barisRun = {}; ringkas = {};
for s = 1:3
    for j = 1:2
        f = dir(fullfile(dirData, sprintf('uji9_th05_%s_%s_run*.txt', skemaKode{s}, jenisKode{j})));
        if isempty(f), fprintf('Belum ada data: uji9_th05_%s_%s_run*.txt\n', skemaKode{s}, jenisKode{j}); continue; end
        semua = [];
        figure('Visible', 'off', 'Position', [40 40 1100 700]);
        for q = 1:numel(f)
            d = dlmread(fullfile(dirData, f(q).name));
            d = d(all(isfinite(d(:,1:6)), 2), :);
            t = d(:,1); r = d(:,2); V = d(:,3); te = d(:,6);
            if size(d,2) >= 9, Vg = d(:,9); else, Vg = zeros(size(t)); end
            if strcmp(jenisKode{j}, 'step')
                m = metrik_step_alat(t, r, V, te);
            else
                m = metrik_gangguan_alat(t, r, V, te, Vg);
            end
            for k = 1:size(m,1)
                barisRun(end+1,:) = [{skemaNama{s}, jenisKode{j}, f(q).name}, num2cell(m(k,:))]; %#ok<SAGROW>
            end
            semua = [semua; m]; %#ok<AGROW>
            subplot(2,1,1); hold on; plot(t, te*D); plot(t, r*D, 'k:'); grid on; ylabel('\theta encoder (derajat)');
            subplot(2,1,2); hold on; plot(t, V); if any(Vg), plot(t, Vg, 'k--'); end; grid on; ylabel('V_m, V_g (V)'); xlabel('t (s)');
        end
        subplot(2,1,1); title(sprintf('%s, %s (%d run)', skemaNama{s}, jenisKode{j}, numel(f)));
        print(gcf, fullfile(dirHasil, sprintf('tahap6_%s_%s.png', skemaKode{s}, jenisKode{j})), '-dpng', '-r110');
        close(gcf);
        % ringkasan (nilai terburuk dari semua step/pulsa dan run, sama dengan tabel simulasi)
        if strcmp(jenisKode{j}, 'step')
            ringkas(end+1,:) = {skemaNama{s}, 'tanpa', numel(f), max(semua(:,3)), maxnan(semua(:,4)), max(abs(semua(:,5))), max(semua(:,7)), NaN}; %#ok<SAGROW>
        else
            ringkas(end+1,:) = {skemaNama{s}, 'dengan', numel(f), NaN, maxnan(semua(:,4)), max(abs(semua(:,5))), max(semua(:,6)), max(semua(:,3))}; %#ok<SAGROW>
        end
    end
end
if isempty(barisRun), fprintf('Belum ada log di %s\n', dirData); return; end
tulis_csv(fullfile(dirHasil, 'tahap6_metrik_per_run.csv'), ...
    {'skema','jenis','file','c1_dari_deg_atau_Vg_V','c2_ke_deg_atau_lama_s','OS_persen_atau_simpangan_deg', ...
     'pita1deg_s','galat_akhir_deg','c6_Vmaks_atau_stdVm','c7_stdVm'}, barisRun);

% bandingkan dengan simulasi tahap 4 (Vstat 0,47 V)
sim = baca_sim(fullfile(dirHasil, 'tahap4_metrik_enam_skenario.csv'));
judul = {'skema','gangguan','jumlah_run','OS_maks_alat','OS_maks_sim','pita1deg_maks_alat_s','pita1deg_maks_sim_s', ...
         'galat_akhir_maks_alat_deg','galat_akhir_maks_sim_deg','std_Vm_diam_alat_V','std_Vm_diam_sim_V', ...
         'simpangan_maks_alat_deg','simpangan_maks_sim_deg'};
out = {};
fprintf('\n%-18s %-7s %4s | %-15s | %-17s | %-19s | %-17s | %-17s\n', 'skema', 'gangg.', 'run', 'OS % alat/sim', 'pita 1 deg s', 'galat akhir deg', 'std Vm diam V', 'simpangan deg');
for k = 1:size(ringkas,1)
    i = find(strcmp(sim.skema, ringkas{k,1}) & strcmp(sim.gangguan, ringkas{k,2}), 1);
    if isempty(i), sv = nan(1,5); else, sv = sim.v(i,:); end
    a = cell2mat(ringkas(k,4:8));
    out(end+1,:) = {ringkas{k,1}, ringkas{k,2}, ringkas{k,3}, a(1), sv(1), a(2), sv(2), a(3), sv(3), a(4), sv(4), a(5), sv(5)}; %#ok<SAGROW>
    fprintf('%-18s %-7s %4d | %6.1f / %-6.1f | %6.2f / %-8.2f | %6.2f / %-10.2f | %6.3f / %-8.3f | %6.1f / %-6.1f\n', ...
        ringkas{k,1}, ringkas{k,2}, ringkas{k,3}, a(1), sv(1), a(2), sv(2), a(3), sv(3), a(4), sv(4), a(5), sv(5));
end
tulis_csv(fullfile(dirHasil, 'tahap6_ringkasan_vs_simulasi.csv'), judul, out);
fprintf('\nTersimpan: hasil/tahap6_metrik_per_run.csv, hasil/tahap6_ringkasan_vs_simulasi.csv, hasil/tahap6_*.png\n');
