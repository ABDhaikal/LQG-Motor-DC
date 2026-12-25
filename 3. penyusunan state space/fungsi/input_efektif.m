function u = input_efektif(V, w, Tc, R, Kt)
%INPUT_EFEKTIF Tegangan efektif u = Vm - (Tc*R/Kt) * arah putar.
%   Gesekan Coulomb Tc setara dengan offset tegangan Tc*R/Kt. Arah putar
%   diambil dari omega terukur bila |omega| > 5 rad/s (tacho punya offset dan
%   noise sekitar +/-1,5 rad/s saat diam), sehingga saat motor diam tidak ada offset.
    arah = sign(w) .* (abs(w) > 5);
    u = V - (Tc*R/Kt) * arah;
end
