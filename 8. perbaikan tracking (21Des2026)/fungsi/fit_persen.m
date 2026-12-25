function f = fit_persen(y, yhat)
%FIT_PERSEN Kecocokan model (NRMSE) dalam persen, sama dengan definisi compare:
%   fit = 100 * (1 - ||y - yhat|| / ||y - mean(y)||)
    f = 100 * (1 - norm(y - yhat) / norm(y - mean(y)));
end
