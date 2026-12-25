%% =========================================================================
%  DEMO PRESENTASI: ANALISIS CEPAT 3 SKEMA KENDALI POSISI MOTOR DC QUANSER
%  Skema: LQG (tanpa integrator) | LQG + Integrator (A) | LQR tanpa Kalman (B)
% =========================================================================
%  Cara pakai saat presentasi:
%    1. Simpan file log LabVIEW (.txt) ke folder "2. Data mentah".
%    2. Edit 3 nama file di bagian PENGATURAN di bawah ini (kosongkan ''
%       jika skema tersebut belum/tidak diuji).
%    3. Pilih mode ('auto', 'step', atau 'gangguan'), lalu tekan RUN (F5).
%
%  Catatan:
%    - Mode 'auto' otomatis mendeteksi perubahan setpoint (Uji Step) DAN
%      dorongan/tahanan tangan (Uji Gangguan), termasuk jika keduanya
%      digabung dalam 1 file rekaman yang sama.
%    - Tidak menimpa file hasil 19 Desember di folder "3. Hasil".
% =========================================================================

clear; clc; close all;

%% ===================== PENGATURAN (EDIT BAGIAN INI) =====================
mode = 'auto';   % Pilihan: 'auto' | 'step' | 'gangguan'

% Isi nama file di dalam folder "2. Data mentah" (kosongkan '' jika tidak dipakai)
file_LQG  = 'uji6_lqg_2026-12-19_run2_gangguan_setpoint30_90_0.txt';
file_LQGI = 'uji6A_lqg_integrator_2026-12-19_run2_gangguan_setpoint30_90_0.txt';
file_LQR  = 'uji6B_lqr_tanpa_kalman_2026-12-19_run2_gangguan_setpoint30_90_0.txt';

% Parameter deteksi & tampilan (umumnya tidak perlu diubah saat demo)
ambang_gangguan_deg = 8.0;   % Ambang |theta_enc - setpoint| untuk deteksi gangguan (derajat)
jeda_setelah_step_s = 0.8;   % Abaikan transien awal setelah setpoint berubah (s)
jendela_step_maks_s = 8.0;   % Durasi maksimum evaluasi tiap step (s)
simpan_hasil        = false; % true = simpan PNG & CSV ke "3. Hasil/demo_presentasi"
%% ========================================================================

here = fileparts(mfilename('fullpath'));
if isempty(here), here = pwd; end
dirData = fullfile(here, '2. Data mentah');
dirOut  = fullfile(here, '3. Hasil', 'demo_presentasi');
if simpan_hasil && ~exist(dirOut, 'dir'), mkdir(dirOut); end

daftarSkema = {
    'LQG (tanpa integrator)', file_LQG,  [0.00 0.35 0.85], 'LQG';
    'LQG + integrator (A)',   file_LQGI, [0.85 0.33 0.10], 'LQGI';
    'LQR tanpa Kalman (B)',   file_LQR,  [0.15 0.60 0.25], 'LQR'
};

% Saring hanya skema yang nama filenya diisi
aktifIdx = find(~cellfun(@(x) isempty(strtrim(x)), daftarSkema(:,2)));
if isempty(aktifIdx)
    error('Minimal satu nama file harus diisi pada bagian PENGATURAN.');
end

fprintf('====================================================================\n');
fprintf('  ANALISIS DEMO PRESENTASI KENDALI POSISI MOTOR DC (mode: %s)\n', upper(mode));
fprintf('====================================================================\n');

semua = struct([]);
tblStepAll = table();
tblGangAll = table();
tblRingkasGang = table();

for idx = 1:numel(aktifIdx)
    s = aktifIdx(idx);
    namaSkema = daftarSkema{s,1};
    namaFile  = strtrim(daftarSkema{s,2});
    warna     = daftarSkema{s,3};
    tag       = daftarSkema{s,4};

    fpath = fullfile(dirData, namaFile);
    if ~exist(fpath, 'file')
        fprintf('\n[ERROR] File tidak ditemukan: %s\n', fpath);
        daftarTxt = dir(fullfile(dirData, '*.txt'));
        fprintf('Daftar file .txt di "2. Data mentah":\n');
        for q = 1:numel(daftarTxt), fprintf('  - %s\n', daftarTxt(q).name); end
        error('Periksa kembali nama file untuk skema %s.', namaSkema);
    end

    d = readmatrix(fpath, 'FileType', 'text');
    if size(d, 2) < 9
        error('Format file %s tidak sesuai (diharapkan 9 kolom).', namaFile);
    end

    t  = d(:,1);
    r  = d(:,2);
    V  = d(:,3);
    w  = d(:,5);
    te = d(:,6);
    th = d(:,7);
    wh = d(:,8);
    D  = 180 / pi;
    ted = te * D;
    thd = th * D;
    rd  = r  * D;

    dt = diff(t);
    fprintf('\n--------------------------------------------------------------------\n');
    fprintf('SKEMA : %s\n', namaSkema);
    fprintf('File  : %s\n', namaFile);
    fprintf('Loop  : durasi %.1f s | %d sampel | dt = %.3f +/- %.3f ms (maks %.1f ms)\n', ...
        t(end), numel(t), mean(dt)*1e3, std(dt)*1e3, max(dt)*1e3);

    % --- Deteksi perubahan setpoint & kejadian gangguan ---
    ist = find(diff(r) ~= 0) + 1;
    ev  = deteksi_gangguan(t, r, ted, rd, ambang_gangguan_deg, jeda_setelah_step_s);

    adaStep = ~isempty(ist) && (strcmpi(mode, 'auto') || strcmpi(mode, 'step'));
    adaGang = ~isempty(ev)  && (strcmpi(mode, 'auto') || strcmpi(mode, 'gangguan'));

    semua(idx).nama    = namaSkema;
    semua(idx).tag     = tag;
    semua(idx).warna   = warna;
    semua(idx).t       = t;
    semua(idx).r       = r;
    semua(idx).rd      = rd;
    semua(idx).V       = V;
    semua(idx).w       = w;
    semua(idx).te      = te;
    semua(idx).ted     = ted;
    semua(idx).thd     = thd;
    semua(idx).wh      = wh;
    semua(idx).ist     = ist;
    semua(idx).ev      = ev;
    semua(idx).adaStep = adaStep;
    semua(idx).adaGang = adaGang;
    semua(idx).stepSeg = struct([]);

    %% 1. ANALISIS UJI STEP (PERUBAHAN SETPOINT)
    if adaStep
        [tblStep, stepSeg] = analisis_step(t, r, V, w, te, th, wh, ist, ev, jendela_step_maks_s, namaSkema);
        semua(idx).stepSeg = stepSeg;
        tblStepAll = [tblStepAll; tblStep]; %#ok<AGROW>

        fprintf('\n  [HASIL UJI STEP - %s]\n', namaSkema);
        disp(tblStep(:, {'dari_deg','ke_deg','OS_persen','tr_s','ts_2persen_s','galat_akhir_deg','std_Vm_transien_V','std_Vm_tunak_V'}));

        figS = plot_step_skema(stepSeg, namaSkema, warna);
        if simpan_hasil
            saveas(figS, fullfile(dirOut, ['demo_' tag '_step.png']));
        end
    elseif strcmpi(mode, 'step')
        fprintf('  [INFO] Tidak ditemukan perubahan setpoint pada file ini.\n');
    end

    %% 2. ANALISIS UJI GANGGUAN (DORONGAN/TAHANAN TANGAN)
    if adaGang
        tblGang = analisis_gangguan(t, r, V, w, ted, rd, ev, namaSkema);
        tblGangAll = [tblGangAll; tblGang]; %#ok<AGROW>

        fprintf('\n  [HASIL UJI GANGGUAN - %s (%d kejadian)]\n', namaSkema, height(tblGang));
        disp(tblGang(:, {'gangguan','setpoint_deg','lama_ditahan_s','simpangan_maks_deg','pulih_5deg_s','pulih_1deg_s','galat_sisa_deg','std_Vm_diam_V'}));

        % Ringkasan statistik gangguan per skema
        p1 = tblGang.pulih_1deg_s; p1v = p1(~isnan(p1));
        if isempty(p1v), p1Mean = NaN; p1Max = NaN; else, p1Mean = mean(p1v); p1Max = max(p1v); end
        tblRingkasGang = [tblRingkasGang; table( ...
            {namaSkema}, height(tblGang), mean(abs(tblGang.simpangan_maks_deg)), ...
            p1Mean, p1Max, mean(abs(tblGang.galat_sisa_deg)), max(abs(tblGang.galat_sisa_deg)), ...
            mean(tblGang.std_Vm_diam_V), max(tblGang.std_Vm_diam_V), ...
            'VariableNames', {'skema','jml_gangguan','simp_abs_rata_deg', ...
            'pulih1_rata_s','pulih1_maks_s','galat_sisa_rata_deg','galat_sisa_maks_deg', ...
            'std_Vm_diam_rata_V','std_Vm_diam_maks_V'})]; %#ok<AGROW>

        [figG, figGZ] = plot_gangguan_skema(t, ted, rd, V, w, wh, ev, tblGang, namaSkema);
        if simpan_hasil
            saveas(figG,  fullfile(dirOut, ['demo_' tag '_gangguan.png']));
            saveas(figGZ, fullfile(dirOut, ['demo_' tag '_gangguan_zoom.png']));
        end
    elseif strcmpi(mode, 'gangguan')
        fprintf('  [INFO] Tidak ditemukan kejadian gangguan (> %.1f derajat) pada file ini.\n', ambang_gangguan_deg);
    end

    %% 3. FALLBACK JIKA TIDAK ADA STEP MAUPUN GANGGUAN
    if ~adaStep && ~adaGang
        fprintf('  [INFO] Menampilkan grafik keseluruhan rekaman.\n');
        figure('Name', ['Overview - ' namaSkema], 'Position', [80 80 1050 680]);
        subplot(3,1,1); plot(t, ted, 'Color', warna, 'LineWidth', 1.2); hold on;
        plot(t, thd, 'r--'); plot(t, rd, 'k:'); grid on; ylabel('\theta (deg)');
        legend('encoder', 'estimasi', 'setpoint', 'Location', 'best');
        title(['Rekaman Keseluruhan: ' namaSkema]);
        subplot(3,1,2); plot(t, V, 'Color', warna, 'LineWidth', 1.1); grid on; ylabel('V_m (V)'); ylim([-11 11]);
        subplot(3,1,3); plot(t, w, 'Color', [0.6 0.6 0.6]); hold on; plot(t, wh, 'r'); grid on;
        ylabel('\omega (rad/s)'); xlabel('t (s)'); legend('tacho', 'estimasi', 'Location', 'best');
    end
end

%% ===================== PERBANDINGAN ANTAR SKEMA =========================
skemaAdaStep = semua([semua.adaStep]);
if numel(skemaAdaStep) >= 2
    fprintf('\n====================================================================\n');
    fprintf('  RINGKASAN PERBANDINGAN UJI STEP (%d SKEMA)\n', numel(skemaAdaStep));
    fprintf('====================================================================\n');
    disp(tblStepAll(:, {'skema','dari_deg','ke_deg','OS_persen','tr_s','ts_2persen_s','galat_akhir_deg','std_Vm_transien_V','std_Vm_tunak_V'}));

    figBS = plot_banding_step(skemaAdaStep, jendela_step_maks_s);
    if simpan_hasil
        saveas(figBS, fullfile(dirOut, 'demo_banding_step.png'));
        writetable(tblStepAll, fullfile(dirOut, 'demo_banding_step.csv'));
    end
end

if height(tblRingkasGang) >= 2
    fprintf('\n====================================================================\n');
    fprintf('  RINGKASAN PERBANDINGAN UJI GANGGUAN (%d SKEMA)\n', height(tblRingkasGang));
    fprintf('====================================================================\n');
    disp(tblRingkasGang);

    figBG = plot_banding_gangguan(tblRingkasGang, semua([semua.adaGang]));
    if simpan_hasil
        saveas(figBG, fullfile(dirOut, 'demo_banding_gangguan.png'));
        writetable(tblRingkasGang, fullfile(dirOut, 'demo_banding_gangguan.csv'));
    end
end

%% ===================== POIN ANALISIS SINGKAT ============================
fprintf('\n====================================================================\n');
fprintf('  POIN CEPAT UNTUK PRESENTASI\n');
fprintf('====================================================================\n');
if ~isempty(tblStepAll)
    skList = unique(tblStepAll.skema, 'stable');
    fprintf('Uji Step (rata-rata lintas semua step):\n');
    for q = 1:numel(skList)
        sub = tblStepAll(strcmp(tblStepAll.skema, skList{q}), :);
        tsValid = sub.ts_2persen_s(~isnan(sub.ts_2persen_s));
        if isempty(tsValid), tsStr = 'NaN'; else, tsStr = sprintf('%.2f s', mean(tsValid)); end
        fprintf('  - %-24s: OS rata %.1f%% | tr %.3f s | ts2%% %s | |galat akhir| %.2f deg | std Vm tunak %.3f V\n', ...
            skList{q}, mean(sub.OS_persen), mean(sub.tr_s, 'omitnan'), tsStr, ...
            mean(abs(sub.galat_akhir_deg)), mean(sub.std_Vm_tunak_V, 'omitnan'));
    end
end
if ~isempty(tblRingkasGang)
    fprintf('Uji Gangguan (rata-rata lintas semua gangguan):\n');
    for q = 1:height(tblRingkasGang)
        fprintf('  - %-24s: %d gangguan | pulih 1 deg %.2f s | |galat sisa| %.2f deg | std Vm diam maks %.3f V\n', ...
            tblRingkasGang.skema{q}, tblRingkasGang.jml_gangguan(q), ...
            tblRingkasGang.pulih1_rata_s(q), tblRingkasGang.galat_sisa_rata_deg(q), ...
            tblRingkasGang.std_Vm_diam_maks_V(q));
    end
end
if simpan_hasil
    fprintf('\nSemua grafik & CSV demo tersimpan di: %s\n', dirOut);
end
fprintf('====================================================================\n');


%% ========================================================================
%  FUNGSI-FUNGSI LOKAL (DETEKSI, METRIK, DAN VISUALISASI)
% =========================================================================

function ev = deteksi_gangguan(t, r, ted, rd, ambangDeg, jedaStep)
    n = numel(t);
    ich = [1; find(diff(r) ~= 0) + 1];
    tsp = zeros(n, 1);
    for k = 1:numel(ich)
        a = ich(k);
        if k < numel(ich), b = ich(k+1) - 1; else, b = n; end
        tsp(a:b) = t(a:b) - t(a);
    end
    if numel(ich) == 1, tsp = t; end

    % Abaikan 1 s kalibrasi awal & jedaStep setelah setpoint berubah
    aktif = abs(ted - rd) > ambangDeg & tsp > jedaStep & t > 1.0;

    ev = zeros(0, 2);
    i = 1;
    while i <= n
        if aktif(i)
            j = i; last = i;
            while j <= n && (aktif(j) || t(j) - t(last) < 0.5) && r(j) == r(i)
                if aktif(j), last = j; end
                j = j + 1;
            end
            % Saring noise sesaat (< 30 ms) atau simpangan puncak terlalu kecil
            seg = i:last;
            if (t(last) - t(i) >= 0.03) && (max(abs(ted(seg) - rd(i))) >= ambangDeg)
                ev(end+1, :) = [i, last]; %#ok<AGROW>
            end
            i = j;
        else
            i = i + 1;
        end
    end
end

function [tblStep, stepSeg] = analisis_step(t, r, V, w, te, th, wh, ist, ev, Tw, namaSkema)
    tblStep = table();
    stepSeg = struct([]);
    D = 180 / pi;

    for j = 1:numel(ist)
        a = ist(j);
        if j < numel(ist), b = ist(j+1) - 1; else, b = numel(t); end

        % Jika ada gangguan di dalam segmen step ini, potong 0.3 s sebelum gangguan pertama
        if ~isempty(ev)
            ig = find(ev(:,1) > a & ev(:,1) <= b, 1);
            if ~isempty(ig)
                bCut = find(t <= t(ev(ig,1)) - 0.3, 1, 'last');
                if ~isempty(bCut) && bCut > a + 10
                    b = bCut;
                end
            end
        end

        k = a:b;
        k = k(t(k) - t(a) <= Tw);
        tt = t(k) - t(a);
        r0 = r(a-1); r1 = r(a); dr = r1 - r0;

        m = hitung_kinerja(tt, (te(k) - r0) * sign(dr), abs(dr), V(k));

        i05 = find(tt >= 0.5, 1);
        if isempty(i05), e05 = NaN; else, e05 = (r1 - te(k(i05))) * D; end
        eAk = (r1 - mean(te(k(tt >= max(0, tt(end) - 0.2))))) * D;

        idxTr = tt > 0.05 & tt < 0.4;
        idxTn = tt > 1.0;
        if sum(idxTr) >= 2, stdVtr = std(V(k(idxTr))); else, stdVtr = NaN; end
        if sum(idxTn) >= 2, stdVtn = std(V(k(idxTn))); else, stdVtn = NaN; end

        tblStep = [tblStep; table( ...
            {namaSkema}, round(r0*D), round(r1*D), m.OS, m.tr, m.ts, e05, eAk, ...
            tt(end), m.umax, stdVtr, stdVtn, ...
            'VariableNames', {'skema','dari_deg','ke_deg','OS_persen','tr_s','ts_2persen_s', ...
            'galat_0p5s_deg','galat_akhir_deg','lama_step_s','umax_V','std_Vm_transien_V','std_Vm_tunak_V'})]; %#ok<AGROW>

        stepSeg(j).tt  = tt;
        stepSeg(j).r0  = round(r0 * D);
        stepSeg(j).r1  = round(r1 * D);
        stepSeg(j).ted = te(k) * D;
        stepSeg(j).thd = th(k) * D;
        stepSeg(j).rd  = r(k)  * D;
        stepSeg(j).V   = V(k);
        stepSeg(j).w   = w(k);
        stepSeg(j).wh  = wh(k);
        stepSeg(j).m   = m;
        stepSeg(j).eAk = eAk;
    end
end

function tblGang = analisis_gangguan(t, r, V, w, ted, rd, ev, namaSkema)
    n = numel(t);
    ich = [1; find(diff(r) ~= 0) + 1];
    dte = gradient(ted, t);
    tblGang = table();

    for k = 1:size(ev, 1)
        a = ev(k,1); b = ev(k,2); seg = a:b; R = rd(a);
        [~, imRel] = max(abs(ted(seg) - R));
        im = seg(imRel);
        smax = ted(im) - R;

        nx = n;
        if k < size(ev, 1), nx = min(nx, ev(k+1, 1) - 1); end
        c = find(ich > b, 1);
        if ~isempty(c), nx = min(nx, ich(c) - 1); end

        irelRel = find(abs(dte(im:nx)) > 150, 1);
        if isempty(irelRel), irel = im; else, irel = im + irelRel - 1; end

        if nx < n || k < size(ev, 1)
            nxCut = find(t <= t(nx) - 0.4, 1, 'last');
            if ~isempty(nxCut), nx = max(irel + 1, nxCut); end
        end

        iAkh = find(t >= t(nx) - 0.3, 1);
        if isempty(iAkh), iAkh = max(irel, nx - 10); end
        akhir = iAkh:nx;
        fin = mean(ted(akhir));

        kk = irel:nx;
        bad1 = find(abs(ted(kk) - fin) >= 1, 1, 'last');
        if isempty(bad1), tp1 = 0; elseif bad1 == numel(kk), tp1 = NaN; else, tp1 = t(kk(bad1+1)) - t(irel); end

        bad5 = find(abs(ted(kk) - R) >= 5, 1, 'last');
        if isempty(bad5), tp5 = 0; elseif bad5 == numel(kk), tp5 = NaN; else, tp5 = t(kk(bad5+1)) - t(irel); end

        tblGang = [tblGang; table( ...
            {namaSkema}, k, round(R), t(a), t(irel), t(irel) - t(a), smax, ...
            max(abs(V(seg))), tp5, tp1, fin, fin - R, mean(V(akhir)), std(V(akhir)), mean(w(akhir)), ...
            'VariableNames', {'skema','gangguan','setpoint_deg','t_mulai_s','t_rilis_s','lama_ditahan_s', ...
            'simpangan_maks_deg','Vm_maks_V','pulih_5deg_s','pulih_1deg_s','posisi_diam_deg', ...
            'galat_sisa_deg','Vm_diam_V','std_Vm_diam_V','omega_tacho_diam_rad_s'})]; %#ok<AGROW>
    end
end

function s = hitung_kinerja(t, y, r, u)
    if r == 0
        s.OS = NaN; s.tr = NaN; s.ts = NaN; s.ess = NaN; s.IAE = NaN; s.umax = max(abs(u));
        return;
    end
    s.OS = max(0, (max(y) - r) / r * 100);
    i10 = find(y >= 0.1 * r, 1);
    i90 = find(y >= 0.9 * r, 1);
    if isempty(i10) || isempty(i90), s.tr = NaN; else, s.tr = t(i90) - t(i10); end
    luar = find(abs(y - r) > 0.02 * abs(r), 1, 'last');
    if isempty(luar), s.ts = 0; elseif luar == numel(t), s.ts = NaN; else, s.ts = t(luar+1); end
    s.ess  = r - mean(y(max(1, end - round(0.05 * numel(y))):end));
    s.IAE  = trapz(t, abs(r - y));
    s.umax = max(abs(u));
end

function fig = plot_step_skema(stepSeg, namaSkema, warna)
    ns = numel(stepSeg);
    fig = figure('Name', ['Uji Step - ' namaSkema], 'Position', [40 60 min(1400, 380*ns+120) 760]);
    for j = 1:ns
        sg = stepSeg(j);
        tPlot = min(max(sg.tt), 0.6);

        % Baris 1: Posisi encoder vs estimasi vs setpoint
        subplot(3, ns, j);
        plot(sg.tt, sg.ted, 'Color', warna, 'LineWidth', 1.4); hold on;
        plot(sg.tt, sg.thd, 'r--', 'LineWidth', 1.0);
        plot(sg.tt, sg.rd,  'k:',  'LineWidth', 1.1);
        xlim([0 tPlot]); grid on;
        title(sprintf('Step %g^\\circ \\rightarrow %g^\\circ (OS %.1f%%, e_{ak} %.2f^\\circ)', ...
            sg.r0, sg.r1, sg.m.OS, sg.eAk));
        if j == 1, ylabel('\theta (deg)'); legend('encoder', 'estimasi', 'setpoint', 'Location', 'southeast'); end

        % Baris 2: Tegangan motor Vm
        subplot(3, ns, ns + j);
        plot(sg.tt, sg.V, 'Color', warna, 'LineWidth', 1.2);
        xlim([0 tPlot]); ylim([-11 11]); grid on;
        if j == 1, ylabel('V_m (V)'); end

        % Baris 3: Kecepatan tacho vs estimasi Kalman
        subplot(3, ns, 2*ns + j);
        plot(sg.tt, sg.w, 'Color', [0.65 0.65 0.65], 'LineWidth', 0.9); hold on;
        plot(sg.tt, sg.wh, 'r', 'LineWidth', 1.2);
        xlim([0 tPlot]); grid on; xlabel('t sejak step (s)');
        if j == 1, ylabel('\omega (rad/s)'); legend('tacho', 'estimasi', 'Location', 'best'); end
    end
    sgtitle(['Uji Step - ' namaSkema], 'FontWeight', 'bold');
end

function [figAll, figZ] = plot_gangguan_skema(t, ted, rd, V, w, wh, ev, tblGang, namaSkema)
    figAll = figure('Name', ['Uji Gangguan - ' namaSkema], 'Position', [60 50 1150 780]);
    ax(1) = subplot(3,1,1);
    plot(t, ted, 'b', 'LineWidth', 1.2); hold on; plot(t, rd, 'k:', 'LineWidth', 1.1);
    grid on; ylabel('\theta (deg)'); legend('encoder', 'setpoint', 'Location', 'best');
    title(sprintf('Uji Gangguan - %s (%d gangguan, area kuning)', namaSkema, size(ev,1)));

    ax(2) = subplot(3,1,2);
    plot(t, V, 'b', 'LineWidth', 1.1); grid on; ylabel('V_m (V)'); ylim([-11 11]);

    ax(3) = subplot(3,1,3);
    plot(t, w, 'Color', [0.65 0.65 0.65]); hold on; plot(t, wh, 'r', 'LineWidth', 1.1);
    grid on; ylabel('\omega (rad/s)'); xlabel('t (s)'); legend('tacho', 'estimasi', 'Location', 'best');

    for s = 1:3
        yl = ylim(ax(s));
        for k = 1:size(ev,1)
            patch(ax(s), [t(ev(k,1)) t(ev(k,2)) t(ev(k,2)) t(ev(k,1))], ...
                [yl(1) yl(1) yl(2) yl(2)], [1 0.9 0.4], 'FaceAlpha', 0.3, ...
                'EdgeColor', 'none', 'HandleVisibility', 'off');
            if s == 1
                text(ax(s), t(ev(k,1)), yl(2), sprintf(' G%d', k), ...
                    'VerticalAlignment', 'top', 'FontWeight', 'bold');
            end
        end
        ylim(ax(s), yl);
        uistack(findobj(ax(s), 'Type', 'line'), 'top');
    end
    linkaxes(ax, 'x'); xlim([0 t(end)]);

    % Zoom per gangguan (maks 12 subplot agar tetap terbaca)
    nShow = min(size(ev, 1), 12);
    nc = min(3, nShow); nr = ceil(nShow / nc);
    figZ = figure('Name', ['Zoom Gangguan - ' namaSkema], 'Position', [90 50 420*nc+60 min(850, 290*nr+80)]);
    for k = 1:nShow
        subplot(nr, nc, k);
        k0 = find(t >= t(ev(k,1)) - 0.25, 1);
        k1 = find(t <= t(ev(k,2)) + 1.2,  1, 'last');
        kk = k0:k1;
        yyaxis left;
        plot(t(kk), ted(kk), 'b-', 'LineWidth', 1.2); hold on;
        plot(t(kk), rd(kk), 'k:'); ylabel('\theta (deg)');
        yyaxis right;
        plot(t(kk), V(kk), 'Color', [0.15 0.6 0.25], 'LineWidth', 1.0); ylabel('V_m (V)'); ylim([-11 11]);
        grid on; xlabel('t (s)');
        title(sprintf('G%d (sp %g^\\circ): simp %.0f^\\circ, p1^\\circ %.2fs, sisa %.1f^\\circ', ...
            k, tblGang.setpoint_deg(k), tblGang.simpangan_maks_deg(k), ...
            tblGang.pulih_1deg_s(k), tblGang.galat_sisa_deg(k)));
    end
    sgtitle(['Zoom Pemulihan Gangguan - ' namaSkema], 'FontWeight', 'bold');
end

function fig = plot_banding_step(skemaAdaStep, Tw)
    nSk = numel(skemaAdaStep);
    nSt = min(arrayfun(@(x) numel(x.stepSeg), skemaAdaStep));
    fig = figure('Name', 'Perbandingan Skema - Uji Step', 'Position', [50 40 1380 760]);

    for j = 1:nSt
        % Baris atas: Galat posisi (r - theta) dalam pita +-5 derajat (pita +-1 deg diarsir)
        subplot(2, nSt, j); hold on;
        patch([0 Tw Tw 0], [-1 -1 1 1], [0.88 0.95 0.88], 'EdgeColor', 'none', 'HandleVisibility', 'off');
        yline(0, 'k:', 'HandleVisibility', 'off');
        for s = 1:nSk
            sg = skemaAdaStep(s).stepSeg(j);
            plot(sg.tt, sg.rd - sg.ted, 'Color', skemaAdaStep(s).warna, ...
                'LineWidth', 1.4, 'DisplayName', skemaAdaStep(s).nama);
        end
        xlim([0 Tw]); ylim([-5 5]); grid on;
        xlabel('t sejak step (s)');
        if j == 1, ylabel('Galat r - \theta (deg)'); legend('Location', 'best'); end
        title(sprintf('Step %d: %g^\\circ \\rightarrow %g^\\circ', j, ...
            skemaAdaStep(1).stepSeg(j).r0, skemaAdaStep(1).stepSeg(j).r1));

        % Baris bawah: Tegangan motor Vm 0.5 s pertama
        subplot(2, nSt, nSt + j); hold on;
        for s = 1:nSk
            sg = skemaAdaStep(s).stepSeg(j);
            plot(sg.tt, sg.V, 'Color', skemaAdaStep(s).warna, ...
                'LineWidth', 1.2, 'DisplayName', skemaAdaStep(s).nama);
        end
        xlim([0 0.5]); ylim([-11 11]); grid on;
        xlabel('t sejak step (s)');
        if j == 1, ylabel('V_m (V)'); end
    end
    sgtitle('Perbandingan Skema - Uji Step (atas: galat r - \theta & pita \pm1^\circ; bawah: V_m 0,5 s pertama)', 'FontWeight', 'bold');
end

function fig = plot_banding_gangguan(tblR, skemaAdaGang)
    fig = figure('Name', 'Perbandingan Skema - Uji Gangguan', 'Position', [100 80 1200 440]);
    n = height(tblR);
    cats = categorical(tblR.skema, tblR.skema);
    cols = vertcat(skemaAdaGang.warna);

    subplot(1,3,1);
    b1 = bar(cats, tblR.pulih1_rata_s, 'FaceColor', 'flat'); b1.CData = cols;
    grid on; ylabel('Waktu pulih 1^\circ rata-rata (s)'); title('Kecepatan Pemulihan');
    for i = 1:n, text(i, tblR.pulih1_rata_s(i), sprintf(' %.2f s', tblR.pulih1_rata_s(i)), ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontWeight', 'bold'); end

    subplot(1,3,2);
    b2 = bar(cats, tblR.galat_sisa_rata_deg, 'FaceColor', 'flat'); b2.CData = cols;
    grid on; ylabel('|Galat sisa| rata-rata (deg)'); title('Ketepatan Kembali ke Setpoint');
    for i = 1:n, text(i, tblR.galat_sisa_rata_deg(i), sprintf(' %.2f^\\circ', tblR.galat_sisa_rata_deg(i)), ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontWeight', 'bold'); end

    subplot(1,3,3);
    b3 = bar(cats, tblR.std_Vm_diam_maks_V, 'FaceColor', 'flat'); b3.CData = cols;
    grid on; ylabel('std V_m saat diam maks (V)'); title('Kehalusan Sinyal Kendali');
    for i = 1:n, text(i, tblR.std_Vm_diam_maks_V(i), sprintf(' %.3f V', tblR.std_Vm_diam_maks_V(i)), ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontWeight', 'bold'); end

    sgtitle('Perbandingan Skema - Uji Gangguan', 'FontWeight', 'bold');
end
