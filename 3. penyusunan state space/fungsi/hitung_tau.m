function [tau, hasil] = hitung_tau(files)
%HITUNG_TAU Konstanta waktu mekanik dari step tegangan Uji 4 (uji cepat).
%   Hanya step non-nol <-> non-nol yang dipakai; step dari/ke 0 V melewati
%   zona mati gesekan Coulomb sehingga dibuang (dokumen Uji 4, Bagian 4.2).
%   Tiap step dicocokkan dengan respons orde-1 bertunda yang tidak harus
%   dimulai dari nol:
%       omega(t) = w0 + (ws - w0)*(1 - exp(-(t - td)/tau)),  t >= td
%   w0 dan ws = rata-rata 40 sampel terakhir level lama dan level baru.
%   Fit memakai fminsearch (tanpa toolbox). tau = rata-rata semua step.
%   hasil = [Va, Vb, tau, td] tiap step.

    nRata = 40;
    hasil = [];
    for k = 1:numel(files)
        d = baca_data(files{k});
        t = d(:,1); V = round(d(:,2), 3); w = d(:,4);
        ubah = find(diff(V) ~= 0) + 1;
        for j = 1:numel(ubah)
            c = ubah(j);
            va = V(c-1); vb = V(c);
            if va == 0 || vb == 0, continue; end
            if j < numel(ubah), akhir = ubah(j+1) - 1; else, akhir = numel(t); end
            if j > 1, awalSeb = ubah(j-1); else, awalSeb = 1; end
            w0 = mean(w(max(c - nRata, awalSeb):c-1));
            ws = mean(w(akhir - nRata + 1:akhir));
            tt = t(c:akhir) - t(c); ww = w(c:akhir);
            model = @(p) w0 + (ws - w0) .* (tt >= p(2)) ...
                         .* (1 - exp(-(tt - p(2)) ./ max(p(1), 1e-4)));
            J = @(p) sum((ww - model(p)).^2);
            p = fminsearch(J, [0.1, 0.01], optimset('Display', 'off', 'MaxFunEvals', 4000));
            hasil(end+1,:) = [va, vb, p(1), max(p(2), 0)]; %#ok<AGROW>
        end
    end
    tau = mean(hasil(:,3));
end
