function p = pressureForBoilingPoint(bp)
%PRESSUREFORBOILINGPOINT  Umkehrung der Kennlinie (Ergebniskorrektur 200):
%   welcher maximale Dampfdruck ergibt den Siedepunkt bp?
%
%   p = pressureForBoilingPoint(170)  -> 1.2 bar
%   Wird von der Simulation benutzt, um eine Fluessigkeit mit bekanntem
%   Siedepunkt nachzubilden. Fuer bp < 100 C wird - wie in boilingPoint -
%   die Gerade zwischen 2 und 3 bar verlaengert; bp >= 260 C ergibt 0.75 bar.

    Tk = [260 200 170 155 130 100];
    Pk = [0.75 0.9 1.2 1.5 2.0 3.0];

    if isnan(bp)
        p = NaN;
        return;
    end
    if bp >= Tk(1)
        p = Pk(1);
        return;
    end
    bp = max(bp, 0);
    for i = 1:numel(Tk) - 1
        if bp <= Tk(i) && bp >= Tk(i+1)
            p = Pk(i) + (Pk(i+1) - Pk(i)) * (Tk(i) - bp) / (Tk(i) - Tk(i+1));
            return;
        end
    end
    slope = (Tk(end-1) - Tk(end)) / (Pk(end) - Pk(end-1));      % C/bar der letzten Geraden
    p = Pk(end) + (Tk(end) - bp) / slope;
end
