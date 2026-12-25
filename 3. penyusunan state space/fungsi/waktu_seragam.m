function ts = waktu_seragam(t)
%WAKTU_SERAGAM Sumbu waktu berjarak seragam untuk lsim.
%   Data uji cepat Uji 4 direkam satu sampel per putaran loop VI (diatur
%   perangkat lunak), sehingga selang antarsampel bergeser 22-29 ms di sekitar
%   25 ms. lsim butuh waktu berjarak sama, jadi sampel dianggap berjarak
%   rata-rata (asumsi yang sama dengan Ts = 0,025 s di dokumen Uji 4).
%   Untuk data yang sudah seragam (run1-run3, 5 ms) hasilnya tidak berubah.
    ts = t(1) + (0:numel(t) - 1).' * mean(diff(t));
end
