function [A, B, C, D] = motor_dc_ss(J, Ts, R, Ke, Kt, b) %#ok<INUSL>
%MOTOR_DC_SS Model grey-box orde-2 motor DC, state x = [theta; omega].
%   Bentuk ini sesuai format ODE-file idgrey: [A,B,C,D] = f(par, Ts, aux...).
%   Persamaan (L diabaikan karena L/R << tau mekanik):
%       d(theta)/dt = omega
%       J d(omega)/dt = (Kt/R) u - (b + Kt*Ke/R) omega
%   u = tegangan efektif = Vm - (Tc*R/Kt)*sign(omega)  (gesekan Coulomb
%   dipindah ke sisi input supaya model tetap linier).
%   Keluaran y = omega (tacho), karena encoder hanya jalur A.

    A = [0, 1;
         0, -(b + Kt*Ke/R)/J];
    B = [0;
         Kt/(R*J)];
    C = [0, 1];
    D = 0;
end
