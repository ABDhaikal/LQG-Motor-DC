function m = metrik_gangguan_alat(t, r, V, te, Vg)
%METRIK_GANGGUAN_ALAT Metrik tiap pulsa gangguan tegangan dari log alat (kolom 9 = Vg).
%   Baris: [Vg_V, lama_pulsa_s, simpangan_maks_deg, pulih_pita1deg_s, galat_akhir_deg, std_Vm_0p5s_V, NaN]
%   Pulih dihitung dari saat Vg kembali 0 sampai theta tetap dalam +-1 derajat dari setpoint,
%   dalam jendela sampai pulsa berikutnya / perubahan setpoint / akhir data.
    D = 180/pi; on = abs(Vg) > 0.1; n = numel(t);
    a0 = find(diff([0; on]) == 1); a1 = find(diff([on; 0]) == -1);
    m = nan(numel(a0), 7);
    ich = find(abs(diff(r)) > 1e-6) + 1;
    for j = 1:numel(a0)
        a = a1(j) + 1; if a > n, continue; end
        b = n;
        if j < numel(a0), b = min(b, a0(j+1) - 1); end
        c = ich(ich > a); if ~isempty(c), b = min(b, c(1) - 1); end
        R = r(a0(j)); kk = a:b;
        dev = max(abs(te(a0(j):b) - R)) * D;
        luar = find(abs(te(kk) - R) > 1/D, 1, 'last');
        if isempty(luar), p1 = 0; elseif luar == numel(kk), p1 = NaN; else, p1 = t(kk(luar+1)) - t(a); end
        ak = kk(t(kk) >= t(b) - 0.5);
        m(j,1:6) = [median(Vg(a0(j):a1(j))), t(a1(j)) - t(a0(j)), dev, p1, (R - mean(te(ak(end-min(40,numel(ak)-1):end))))*D, std(V(ak))];
    end
    m = m(~isnan(m(:,1)), :);
end
