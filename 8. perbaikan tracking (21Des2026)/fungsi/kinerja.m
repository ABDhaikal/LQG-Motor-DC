function s = kinerja(t, y, r, u)
%KINERJA Metrik respons step (sama dengan tahap 4): overshoot (%), waktu naik
%   10-90 % (s), waktu tunak 2 % (s), galat tunak (rad), IAE, |u| maksimum (V).
    s.OS = max(0, (max(y) - r)/r*100);
    i10 = find(y >= 0.1*r, 1); i90 = find(y >= 0.9*r, 1);
    if isempty(i10) || isempty(i90), s.tr = NaN; else, s.tr = t(i90) - t(i10); end
    luar = find(abs(y - r) > 0.02*abs(r), 1, 'last');
    if isempty(luar), s.ts = 0; elseif luar == numel(t), s.ts = NaN; else, s.ts = t(luar+1); end
    s.ess = r - mean(y(end - round(0.05*numel(y)):end));
    s.IAE = trapz(t, abs(r - y));
    s.umax = max(abs(u));
end
