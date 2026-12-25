function [b, Tc] = hitung_b_Tc(titik, Kt)
%HITUNG_B_TC Gesekan viskos b dan Coulomb Tc (Uji 3) dari titik tunak Uji 2.
%   Pada kondisi tunak torsi motor = torsi gesek:
%       Kt*i = b*omega + Tc*sign(omega)
%   diselesaikan dengan kuadrat terkecil. titik = [Vm, omega, i].

    w = titik(:,2); i = titik(:,3);
    X = [w, sign(w)];
    theta = X \ (Kt * i);
    b = theta(1); Tc = theta(2);
end
