function K = hitung_lqr_c(A, B, Q, R)
% LQR kontinu (pembanding desain lama tahap 4), Riccati lewat Schur Hamiltonian.
    if exist('lqr', 'file') == 2 && ~exist('OCTAVE_VERSION', 'builtin'), K = lqr(A, B, Q, R); return; end
    n = size(A,1); Hm = [A, -B/R*B.'; -Q, -A.'];
    [V, D] = eig(Hm); ev = diag(D); V = V(:, real(ev) < 0);
    P = real(V(n+1:end,:) / V(1:n,:)); K = R \ (B.'*P);
end
