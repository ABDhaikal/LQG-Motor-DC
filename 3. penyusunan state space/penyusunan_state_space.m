n%% 3. PENYUSUNAN STATE SPACE - Motor DC QNET DCMCT (NI ELVIS II+)
% Langkah sesuai flowchart penelitian LQG:
%   A. Hitung parameter fisik dari DATA MENTAH Uji 1-4 (tanpa angka hardcode)
%        Uji 1 -> R,  Uji 2 -> Ke = Kt,  Uji 3 -> b, Tc,  Uji 4 -> tau, J awal
%   B. Susun model grey-box orde-2, state x = [theta; omega], input Vm
%        R, Ke, Kt, b tetap; J diestimasi dari data step Uji 4
%        Uji 4: HANYA data uji cepat (15 Des, U4_*.csv) dipakai untuk estimasi;
%        data step run1-run3 (16 Des) dan U4_validasi dipakai sebagai validasi.
%   C. Validasi dengan data PRBS (Uji 5), hitung fit % (NRMSE seperti compare)
%   D. Pembanding black-box orde-2 (ssest bila ada System Identification
%      Toolbox; bila tidak ada, ARX orde-2 kuadrat terkecil)
%
% Jalankan dari folder ini. Hasil disimpan di folder "hasil".

clear; clc; close all;
here = fileparts(mfilename('fullpath'));
if isempty(here), here = pwd; end
addpath(fullfile(here, 'fungsi'));
dirData = fullfile(here, '..', '2. Identifikasi parameter (4 pengujian)');
dirHasil = fullfile(here, 'hasil');
if ~exist(dirHasil, 'dir'), mkdir(dirHasil); end
fLog = fullfile(dirHasil, 'log_penyusunan_state_space.txt'); if exist(fLog, 'file'), delete(fLog); end
diary(fLog); diary on;

punyaIdent = exist('idgrey', 'file') == 2 && license('test', 'Identification_Toolbox');
fprintf('System Identification Toolbox tersedia: %d\n\n', punyaIdent);

fUji1 = daftar(fullfile(dirData, 'Pengujian 1', '2. Data mentah'), 'Uji1_R_*.txt');
fUji2 = daftar(fullfile(dirData, 'Pengujian 2', '2. Data mentah'), 'uji2_data_*.txt');
dirUji4 = fullfile(dirData, 'Pengujian 4', '2. Data mentah');
fU4    = daftar(fullfile(dirUji4, 'uji cepat 15Des2026'), 'U4_*.csv');
isVal  = contains(fU4, 'U4_validasi');
fUji4  = fU4(~isVal);                                           % estimasi: uji cepat
fUji4V = [daftar(dirUji4, 'uji4_step_*.txt'), fU4(isVal)];      % validasi: run1-3 + U4_validasi
fPRBS = daftar(fullfile(dirData, 'Pengujian 5 (PRBS)', '2. Data mentah'), 'uji5_prbs_*.txt');

%% A. PARAMETER FISIK DARI DATA MENTAH
[R, tabR] = hitung_R(fUji1);
fprintf('Uji 1: R = %.3f ohm (std %.3f, median %.3f, %d run)\n', ...
    R, std(tabR.R_ohm), median(tabR.R_ohm), height(tabR));

[Ke, Kerun, titik] = hitung_Ke(fUji2, R);
Kt = Ke;   % satuan SI
fprintf('Uji 2: Ke = Kt = %.5f V.s/rad (std %.5f, %d run)\n', Ke, std(Kerun), numel(Kerun));

[b, Tc] = hitung_b_Tc(titik, Kt);
fprintf('Uji 3: b = %.3e N.m.s/rad, Tc = %.3e N.m (offset tegangan Tc*R/Kt = %.3f V)\n', ...
    b, Tc, Tc*R/Kt);

[tau, hasilStep] = hitung_tau(fUji4);
J0 = tau * (b + Kt*Ke/R);
fprintf('Uji 4: tau = %.4f s (std %.4f, %d step)  ->  J awal = %.4e kg.m^2\n\n', ...
    tau, std(hasilStep(:,3)), size(hasilStep,1), J0);

%% B. GREY-BOX ORDE-2: ESTIMASI J DARI DATA STEP UJI 4
Ts = [];
U = {}; Y = {}; T = {};
for k = 1:numel(fUji4)
    d = baca_data(fUji4{k});
    T{k} = waktu_seragam(d(:,1)); Y{k} = d(:,4);
    U{k} = input_efektif(d(:,2), d(:,4), Tc, R, Kt);
    Ts = mean(diff(d(:,1)));
end

if punyaIdent
    % --- jalur toolbox: idgrey + greyest ---
    m0 = idgrey('motor_dc_ss', {'J', J0}, 'c', {R, Ke, Kt, b});
    m0.Structure.Parameters.Minimum = J0/10;
    m0.Structure.Parameters.Maximum = J0*10;
    dat = iddata(Y{1}, U{1}, Ts);
    for k = 2:numel(U), dat = merge(dat, iddata(Y{k}, U{k}, Ts)); end
    opt = greyestOptions('InitialState', 'zero', 'Display', 'off');
    mGrey = greyest(dat, m0, opt);
    J = getpvec(mGrey);
    metode = 'idgrey + greyest';
else
    % --- jalur tanpa toolbox: fminsearch + lsim (Control System Toolbox) ---
    biaya = @(logJ) biaya_sim(exp(logJ), U, Y, T, R, Ke, Kt, b);
    logJ = fminsearch(biaya, log(J0), optimset('Display', 'off', 'TolX', 1e-6));
    J = exp(logJ);
    metode = 'fminsearch + lsim (setara greyest, output-error)';
end
fprintf('Grey-box (%s): J = %.4e kg.m^2 (J awal %.4e)\n', metode, J, J0);

[A, B, C, D] = motor_dc_ss(J, 0, R, Ke, Kt, b);
sysGrey = ss(A, B, C, D, 'StateName', {'theta', 'omega'}, ...
    'InputName', 'u_eff', 'OutputName', 'omega');
Cfull = eye(2); Dfull = [0; 0];   % bila theta dan omega sama-sama diukur
fprintf('\nModel state space x = [theta; omega], u = Vm efektif:\n');
disp('A ='); disp(A); disp('B ='); disp(B); disp('C (y = omega) ='); disp(C); disp('D ='); disp(D);
fprintf('Konstanta waktu 1/|A(2,2)| = %.4f s, gain DC omega/u = %.3f rad/s/V\n\n', ...
    -1/A(2,2), -B(2)/A(2,2));

% fit model pada data step (estimasi)
figure('Name', 'Step Uji 4', 'Position', [50 50 1100 700]);
for k = 1:numel(U)
    yh = lsim(sysGrey, U{k}, T{k});
    subplot(numel(U), 1, k);
    plot(T{k}, Y{k}, '.', 'MarkerSize', 3); hold on; plot(T{k}, yh, 'r', 'LineWidth', 1);
    grid on; ylabel('\omega (rad/s)');
    [~, nm] = fileparts(fUji4{k});
    title(sprintf('Estimasi %s: fit %.1f %%', strrep(nm, '_', '\_'), fit_persen(Y{k}, yh)));
end
xlabel('t (s)'); legend('data tacho', 'model grey-box');
saveas(gcf, fullfile(dirHasil, 'grafik_greybox_step_uji4.png'));

% validasi model pada data step yang TIDAK dipakai estimasi
fprintf('Validasi step Uji 4 (fit %% NRMSE, output omega):\n');
hasilVal4 = {};
figure('Name', 'Validasi step Uji 4', 'Position', [60 40 1100 700]);
for k = 1:numel(fUji4V)
    d = baca_data(fUji4V{k}); t = waktu_seragam(d(:,1)); y = d(:,4);
    u = input_efektif(d(:,2), y, Tc, R, Kt);
    x0 = [0; y(1)];                       % U4_validasi dimulai saat motor sudah berputar
    yh = lsim(sysGrey, u, t, x0);
    f = fit_persen(y, yh);
    [~, nm] = fileparts(fUji4V{k});
    fprintf('  %-32s %6.1f %%\n', nm, f);
    hasilVal4(end+1,:) = {nm, f}; %#ok<AGROW>
    subplot(numel(fUji4V), 1, k);
    plot(t, y, '.', 'MarkerSize', 3); hold on; plot(t, yh, 'r', 'LineWidth', 1);
    grid on; ylabel('\omega (rad/s)');
    title(sprintf('Validasi %s: fit %.1f %%', strrep(nm, '_', '\_'), f));
end
xlabel('t (s)'); legend('data tacho', 'model grey-box');
saveas(gcf, fullfile(dirHasil, 'grafik_validasi_step_uji4.png'));
fprintf('\n');

%% C + D. VALIDASI PRBS DAN PEMBANDING BLACK-BOX
dE = baca_data(fPRBS{contains(fPRBS, 'estimasi')});
uE = input_efektif(dE(:,2), dE(:,4), Tc, R, Kt); yE = dE(:,4); TsP = mean(diff(dE(:,1)));
if punyaIdent
    sysBB = ss(ssest(iddata(yE, uE, TsP), 2, 'Ts', 0, ssestOptions('Display', 'off')));
    namaBB = 'ssest orde-2';
else
    % ARX orde-2: y(k) = -a1 y(k-1) - a2 y(k-2) + b1 u(k-1) + b2 u(k-2)
    Phi = [-yE(2:end-1), -yE(1:end-2), uE(2:end-1), uE(1:end-2)];
    th = Phi \ yE(3:end);
    sysBB = ss(tf([0 th(3) th(4)], [1 th(1) th(2)], TsP));
    namaBB = 'ARX orde-2 (kuadrat terkecil)';
end

fprintf('Validasi PRBS (fit %% NRMSE, output omega):\n');
fprintf('%-48s %12s %12s\n', 'file', 'grey-box', namaBB);
hasilVal = {};
figure('Name', 'Validasi PRBS', 'Position', [80 30 1100 900]);
for k = 1:numel(fPRBS)
    d = baca_data(fPRBS{k}); t = d(:,1); y = d(:,4);
    u = input_efektif(d(:,2), y, Tc, R, Kt);
    yG = lsim(sysGrey, u, t);
    if isct(sysBB), yB = lsim(sysBB, u, t); else, yB = lsim(sysBB, u); end
    m = t > 1.3 & t < t(find(abs(d(:,2)) > 0, 1, 'last'));   % bagian PRBS saja
    fG = fit_persen(y(m), yG(m)); fB = fit_persen(y(m), yB(m));
    [~, nm] = fileparts(fPRBS{k});
    fprintf('%-48s %11.1f%% %11.1f%%\n', nm, fG, fB);
    hasilVal(end+1,:) = {nm, fG, fB}; %#ok<SAGROW>
    subplot(numel(fPRBS), 1, k);
    plot(t, y, 'Color', [0.6 0.6 0.6]); hold on; plot(t, yG, 'r'); plot(t, yB, 'b--');
    grid on; ylabel('\omega'); xlim([0 t(end)]);
    title(sprintf('%s | grey-box %.1f%% | %s %.1f%%', strrep(nm, '_', '\_'), fG, namaBB, fB), 'FontSize', 8);
end
xlabel('t (s)'); legend('data', 'grey-box', namaBB);
saveas(gcf, fullfile(dirHasil, 'grafik_validasi_prbs.png'));

%% SIMPAN HASIL
param = table(["R";"Ke";"Kt";"b";"Tc";"tau";"J_awal";"J_greybox"], ...
    [R; Ke; Kt; b; Tc; tau; J0; J], ...
    ["ohm";"V.s/rad";"N.m/A";"N.m.s/rad";"N.m";"s";"kg.m^2";"kg.m^2"], ...
    'VariableNames', {'parameter', 'nilai', 'satuan'});
writetable(param, fullfile(dirHasil, 'parameter_identifikasi.csv'));
writetable(cell2table(hasilVal, 'VariableNames', {'file', 'fit_greybox_persen', 'fit_blackbox_persen'}), ...
    fullfile(dirHasil, 'validasi_prbs.csv'));
writetable(tabR, fullfile(dirHasil, 'R_per_run.csv'));
writetable(cell2table(hasilVal4, 'VariableNames', {'file', 'fit_greybox_persen'}), ...
    fullfile(dirHasil, 'validasi_step_uji4.csv'));
save(fullfile(dirHasil, 'model_state_space.mat'), 'A', 'B', 'C', 'D', 'Cfull', 'Dfull', ...
    'sysGrey', 'sysBB', 'R', 'Ke', 'Kt', 'b', 'Tc', 'tau', 'J', 'J0', 'metode');
fprintf('\nHasil tersimpan di folder: %s\n', dirHasil);
diary off;

%% ------------------------------------------------------------------------
function f = daftar(folder, pola)
% Daftar path lengkap file yang cocok dengan pola, urut nama.
    s = dir(fullfile(folder, pola));
    f = sort(fullfile(folder, {s.name}));
end

function e = biaya_sim(J, U, Y, T, R, Ke, Kt, b)
% Jumlah kuadrat galat simulasi (output-error) seluruh data step.
    [A, B, C, D] = motor_dc_ss(J, 0, R, Ke, Kt, b);
    sys = ss(A, B, C, D);
    e = 0;
    for k = 1:numel(U)
        e = e + sum((Y{k} - lsim(sys, U{k}, T{k})).^2);
    end
end
