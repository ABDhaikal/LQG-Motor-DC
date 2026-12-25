function yh = simulasi_orde1(v, y0, K, c, tau, Ts)
%SIMULASI_ORDE1 Simulasi diskret (ZOH) model motor orde-1 dengan zona mati.
%   tau*dw/dt = u - w,  u = K*Vm + c  bila Vm ~= 0,  u = 0 bila Vm = 0
%   v : urutan Vm (V), y0 : kecepatan awal (rad/s), Ts : periode sampling (s)

    a  = exp(-Ts/tau);
    yh = zeros(size(v));
    yh(1) = y0;
    for k = 1:numel(v) - 1
        if v(k) ~= 0, u = K*v(k) + c; else, u = 0; end
        yh(k+1) = a*yh(k) + (1 - a)*u;
    end
end
