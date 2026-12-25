function [dev, tPulih, gA, sV] = metrik_gangguan(o, tMulai, tLepas, tAkhir, r)
%METRIK_GANGGUAN Metrik tiap gangguan: simpangan maks selama gangguan (derajat), waktu dari
%   gangguan dilepas sampai theta encoder tetap dalam pita 1 derajat dari setpoint (s),
%   galat akhir r - theta (derajat), std Vm 0,5 s terakhir (V).
    h = o.t(2) - o.t(1); n = numel(tLepas);
    dev = zeros(1,n); tPulih = dev; gA = dev; sV = dev;
    for j = 1:n
        a0 = find(o.t >= tMulai(j), 1);
        a = find(o.t >= tLepas(j), 1); b = find(o.t >= tAkhir(j), 1) - 1;
        dev(j) = max(abs(o.thEnc(a0:b) - r)) * 180/pi;
        kk = a:b; luar = find(abs(o.thEnc(kk) - r) > pi/180, 1, 'last');
        if isempty(luar), tPulih(j) = 0; elseif luar == numel(kk), tPulih(j) = NaN; else, tPulih(j) = luar*h; end
        gA(j) = (r - o.thEnc(b)) * 180/pi;
        sV(j) = std(o.V(b - round(0.5/h) + 1:b));
    end
end
