function [Ke, Kerun, titik] = hitung_Ke(files, R)
%HITUNG_KE Konstanta GGL balik dari Uji 2 (tegangan bertingkat).
%   Pada kondisi tunak: Vm - R*i = Ke*omega (L diabaikan).
%   Untuk tiap segmen tegangan konstan diambil rata-rata 1/2 akhir segmen.
%   Segmen dengan |omega| < 5 rad/s (motor diam karena gesekan statis) dibuang.
%   Ke run = kemiringan fit (Vm - R*i) terhadap omega. Ke = rata-rata run.
%   titik = [Vm, omega, i] semua segmen valid (dipakai untuk b dan Tc).

    Kerun = zeros(numel(files), 1);
    titik = [];
    for k = 1:numel(files)
        d = baca_data(files{k});
        V = d(:,2); ic = -d(:,3); w = d(:,4);
        seg = segmen_konstan(V, 300);
        P = [];
        for s = seg
            if s.v == 0, continue; end
            n = numel(s.idx);
            ambil = s.idx(round(n/2):end);
            wm = mean(w(ambil)); im = mean(ic(ambil));
            if abs(wm) > 5
                P(end+1,:) = [s.v, wm, im]; %#ok<AGROW>
            end
        end
        p = polyfit(P(:,2), P(:,1) - R*P(:,3), 1);
        Kerun(k) = p(1);
        titik = [titik; P]; %#ok<AGROW>
    end
    Ke = mean(Kerun);
end
