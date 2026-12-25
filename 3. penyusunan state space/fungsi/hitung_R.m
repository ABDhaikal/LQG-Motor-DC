function [R, tabel] = hitung_R(files)
%HITUNG_R Resistansi jangkar dari Uji 1 (rotor ditahan, omega = 0 -> V = R*i).
%   Untuk tiap run: arus tiap tingkat tegangan = rata-rata 2/3 akhir segmen
%   (kondisi tunak), tanda dibalik, dikurangi offset arus saat 0 V.
%   R run = kemiringan regresi linier V terhadap i. R = rata-rata semua run.

    Rrun = zeros(numel(files), 1);
    nama = strings(numel(files), 1);
    for k = 1:numel(files)
        d = baca_data(files{k});
        V = d(:,2); ic = -d(:,3);
        offset = mean(ic(abs(V) < 1e-6));
        seg = segmen_konstan(V, 30);
        Vt = []; It = [];
        for s = seg
            if s.v == 0, continue; end
            n = numel(s.idx);
            ambil = s.idx(round(n/3):end);
            Vt(end+1,1) = s.v;                          %#ok<AGROW>
            It(end+1,1) = mean(ic(ambil)) - offset;     %#ok<AGROW>
        end
        p = polyfit(It, Vt, 1);
        Rrun(k) = p(1);
        [~, nm] = fileparts(files{k}); nama(k) = nm;
    end
    R = mean(Rrun);
    tabel = table(nama, Rrun, 'VariableNames', {'file', 'R_ohm'});
end
