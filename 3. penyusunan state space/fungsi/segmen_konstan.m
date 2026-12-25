function seg = segmen_konstan(V, minLen)
%SEGMEN_KONSTAN Mencari segmen berurutan dengan tegangan Vm konstan.
%   seg = segmen_konstan(V, minLen) mengembalikan struct array dengan field
%   .v (nilai tegangan), .idx (indeks sampel segmen). Segmen yang lebih pendek
%   dari minLen sampel diabaikan.

    Vr = round(V, 3);
    batas = [1; find(diff(Vr) ~= 0) + 1; numel(Vr) + 1];
    seg = struct('v', {}, 'idx', {});
    for k = 1:numel(batas) - 1
        idx = (batas(k):batas(k+1) - 1).';
        if numel(idx) >= minLen
            seg(end+1).v = Vr(idx(1)); %#ok<AGROW>
            seg(end).idx = idx;
        end
    end
end
