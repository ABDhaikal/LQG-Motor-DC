function m = metrik_step_alat(t, r, V, te)
%METRIK_STEP_ALAT Metrik tiap step setpoint dari log alat (theta encoder).
%   Baris: [dari_deg, ke_deg, OS_persen, pita1deg_s, galat_akhir_deg, Vmaks_V, std_Vm_1s_terakhir_V]
    D = 180/pi; ist = find(abs(diff(r)) > 1e-6) + 1; m = zeros(numel(ist), 7);
    for j = 1:numel(ist)
        a = ist(j); if j < numel(ist), b = ist(j+1) - 1; else, b = numel(t); end
        k = a:b; tt = t(k) - t(a); r0 = r(a-1); r1 = r(a); dr = r1 - r0;
        y = (te(k) - r0) * sign(dr);
        OS = max(0, (max(y) - abs(dr)) / abs(dr) * 100);
        luar = find(abs(te(k) - r1) > 1/D, 1, 'last');
        if isempty(luar), p1 = 0; elseif luar == numel(k), p1 = NaN; else, p1 = tt(luar+1); end
        gA = (r1 - mean(te(k(tt >= tt(end) - 0.2)))) * D;
        m(j,:) = [r0*D, r1*D, OS, p1, gA, max(abs(V(k))), std(V(k(tt >= tt(end) - 1)))];
    end
end
