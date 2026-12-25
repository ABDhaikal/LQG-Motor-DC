function [Ad, Bd] = diskretisasi(A, B, Ts)
%DISKRETISASI Model diskret ZOH: x(k+1) = Ad x(k) + Bd u(k).
%   Memakai eksponensial matriks augmented (tanpa toolbox), sama dengan c2d(...,'zoh').
    n = size(A, 1); m = size(B, 2);
    E = expm([A, B; zeros(m, n + m)] * Ts);
    Ad = E(1:n, 1:n);
    Bd = E(1:n, n+1:end);
end
