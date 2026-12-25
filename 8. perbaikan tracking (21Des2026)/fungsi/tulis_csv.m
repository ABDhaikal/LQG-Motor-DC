function tulis_csv(file, judul, data)
%TULIS_CSV Menulis tabel angka ke CSV (berjalan di MATLAB dan Octave).
%   judul : cell 1 x m nama kolom, data : matriks n x m atau cell n x m.
    f = fopen(file, 'w');
    fprintf(f, '%s\n', strjoin(judul, ','));
    for i = 1:size(data, 1)
        baris = cell(1, size(data, 2));
        for j = 1:size(data, 2)
            if iscell(data), v = data{i,j}; else, v = data(i,j); end
            if ischar(v), baris{j} = v; else, baris{j} = sprintf('%.6g', v); end
        end
        fprintf(f, '%s\n', strjoin(baris, ','));
    end
    fclose(f);
end
