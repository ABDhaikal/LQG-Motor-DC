function [OS, t1, gA, sV] = metrik_profil(o, tStep, Tsim)
%METRIK_PROFIL Metrik tiap step pada profil setpoint bertingkat (dari theta encoder).
%   OS (%), t1 = waktu sampai tetap di pita 1 derajat (s), gA = galat akhir r - theta (derajat),
%   sV = std Vm 0,5 s terakhir segmen (V).
    n = numel(tStep); OS = zeros(1,n); t1 = OS; gA = OS; sV = OS; h = o.t(2) - o.t(1);
    for j = 1:n
        a = find(o.t >= tStep(j), 1);
        if j < n, b = find(o.t >= tStep(j+1), 1) - 1; else, b = numel(o.t); end
        r0 = o.r(a-1); r1 = o.r(a); dr = r1 - r0; kk = a:b;
        y = (o.thEnc(kk) - r0) * sign(dr);
        OS(j) = max(0, (max(y) - abs(dr)) / abs(dr) * 100);
        luar = find(abs(o.thEnc(kk) - r1) > pi/180, 1, 'last');
        if isempty(luar), t1(j) = 0; elseif luar == numel(kk), t1(j) = NaN; else, t1(j) = luar*h; end
        gA(j) = (r1 - o.thEnc(b)) * 180/pi;
        sV(j) = std(o.V(b - round(0.5/h) + 1:b));
    end
end
