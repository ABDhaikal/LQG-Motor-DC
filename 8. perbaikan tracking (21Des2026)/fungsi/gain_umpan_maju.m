function [CF, xs, us, B12, B22] = gain_umpan_maju(Ad, Bd, H, CB)
%GAIN_UMPAN_MAJU Gain umpan maju untuk set point tidak nol (Stengel,
%   Optimal Control and Estimation; MAE 546 "Linear-Quadratic Control
%   System Design", bagian nonzero set point), versi diskret.
%   Titik tunak (x*, u*) yang memberi keluaran y = H x = yC:
%       x* = Ad x* + Bd u*,  H x* = yC
%   =>  [x*; u*] = [Ad - I, Bd; H, 0]^-1 [0; yC] = [B11 B12; B21 B22] [0; yC]
%   Hukum kendali: u = u* - CB (x - x*) = CF yC - CB x,   CF = B22 + CB B12
%   Keluaran: CF, titik tunak per satuan yC (xs = B12, us = B22).
    n = size(Ad, 1); m = size(Bd, 2); p = size(H, 1);
    Minv = [Ad - eye(n), Bd; H, zeros(p, m)] \ eye(n + m);
    B12 = Minv(1:n, n+1:end);
    B22 = Minv(n+1:end, n+1:end);
    CF = B22 + CB * B12;
    xs = B12; us = B22;
end
