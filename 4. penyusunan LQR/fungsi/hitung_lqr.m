function [K, P] = hitung_lqr(A, B, Q, R)
%HITUNG_LQR Gain LQR kontinu: u = -K x, meminimalkan integral(x'Qx + u'Ru).
%   Memakai lqr (Control System Toolbox) bila tersedia. Bila tidak, Riccati
%   diselesaikan sendiri lewat dekomposisi Schur matriks Hamiltonian.

    if exist('lqr', 'file') == 2
        [K, P] = lqr(A, B, Q, R);
        return
    end
    n = size(A, 1);
    H = [A, -B/R*B.'; -Q, -A.'];
    [U, T] = schur(H, 'real');
    [U, ~] = ordschur(U, T, 'lhp');          % vektor stabil di depan
    X1 = U(1:n, 1:n); X2 = U(n+1:end, 1:n);
    P = real(X2 / X1); P = (P + P.')/2;
    K = R \ (B.' * P);
end
