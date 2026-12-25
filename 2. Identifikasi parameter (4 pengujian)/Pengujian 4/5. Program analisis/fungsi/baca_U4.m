function d = baca_U4(file)
%BACA_U4 Membaca data uji cepat Uji 4 (CSV dipisah koma, tanpa judul).
%   d = baca_U4(file) mengembalikan matriks N x 4:
%   [t (s), Vm (V), omega (rad/s), i (A)]
%   Vm adalah tegangan perintah (AO x 2,3), bukan tegangan terukur di motor.
%   Tanda arus sudah dibalik (x -1) di VI saat perekaman.

    d = readmatrix(file, 'FileType', 'text', 'Delimiter', ',');
end
