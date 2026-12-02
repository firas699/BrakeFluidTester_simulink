function [rate, duty] = heaterRate(T, cutoff)
%HEATERRATE  Heizungsregler: Heizleistung abhaengig vom Abstand zum Abschaltpunkt.
%
%   Je naeher die Temperatur am Abschaltpunkt ist, desto kleiner die
%   Einschaltdauer (duty). rate ist die daraus folgende Aufheizrate [C/s].
%   Wird sowohl von der MATLAB-Simulation als auch vom Simulink-Modell benutzt.

    err = cutoff - T;
    if     err > 80, duty = 6/7;
    elseif err > 50, duty = 0.5;
    elseif err > 30, duty = 1/3;
    elseif err > 10, duty = 0.2;
    elseif err > 5,  duty = 0.11;
    else,            duty = 0.05;
    end
    rate = max(0.45, 2.6 * duty);   % [C/s]; Nachwaerme sorgt fuer Mindestanstieg
end
