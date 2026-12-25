function y = maxnan(x)
%MAXNAN Maksimum yang mengabaikan NaN; NaN bila semua NaN (pita 1 derajat tidak tercapai).
    if any(isnan(x)), y = NaN; else, y = max(x); end
end
