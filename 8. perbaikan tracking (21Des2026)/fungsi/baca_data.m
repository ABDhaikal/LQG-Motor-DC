function d = baca_data(file)
%BACA_DATA Membaca file data mentah LabVIEW (tanpa judul).
%   d = baca_data(file) mengembalikan matriks N x 5:
%   [t (s), Vm (V), i (A), omega tacho (rad/s), posisi encoder (rad)]
%   Dua format didukung:
%   - .txt (Uji 1-5, 16 Des): dipisah tab, 5 kolom, desimal koma atau titik.
%     Tanda arus dari sensor terbalik; koreksi dilakukan di fungsi pengolah.
%     Kolom 5 data lama dihitung dengan N = 2048; salinan terkoreksi N = 1440
%     ada di subfolder "terkoreksi N1440" (kolom 5 tidak dipakai script tahap 3).
%   - .csv (uji cepat Uji 4, 15 Des): dipisah koma, 4 kolom [t, Vm, omega, i].
%     Arus di file ini sudah dibalik (x -1) oleh VI, jadi di sini dibalik lagi
%     supaya konvensinya sama dengan file .txt. Posisi tidak direkam -> NaN.

    [~, ~, ext] = fileparts(file);
    if strcmpi(ext, '.csv')
        c = readmatrix(file, 'FileType', 'text', 'Delimiter', ',');
        d = [c(:,1), c(:,2), -c(:,4), c(:,3), nan(size(c,1), 1)];
        return
    end
    teks = fileread(file);
    teks = strrep(teks, ',', '.');
    d = sscanf(teks, '%f');
    d = reshape(d, 5, []).';
end
