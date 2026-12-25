function s = baca_sim(file)
%BACA_SIM Membaca hasil/tahap4_metrik_enam_skenario.csv (Vstat 0,47 V saja).
%   s.skema, s.gangguan (cell), s.v = [OS, pita1deg, galat_akhir, std_Vm_diam, simpangan]
    s.skema = {}; s.gangguan = {}; s.v = zeros(0,5);
    if ~exist(file, 'file'), return; end
    f = fopen(file, 'r'); fgetl(f);
    while true
        L = fgetl(f); if ~ischar(L), break; end
        c = strsplit(L, ',');
        if abs(str2double(c{1}) - 0.47) > 1e-3, continue; end
        s.skema{end+1,1} = c{2}; s.gangguan{end+1,1} = c{3};
        s.v(end+1,:) = str2double(c([4 5 6 7 8]));
    end
    fclose(f);
end
