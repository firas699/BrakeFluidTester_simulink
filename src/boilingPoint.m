function bp = boilingPoint(pMax, resultCorr)
%BOILINGPOINT  Siedepunkt der Bremsfluessigkeit aus dem maximalen Dampfdruck.
%
%   bp = boilingPoint(pMax)             % Ergebniskorrektur = 200 (neutral)
%   bp = boilingPoint(pMax, resultCorr)
%
%   Stueckweise lineare Kennlinie zwischen den Stuetzpunkten
%       p [bar] : 0.75  0.9  1.2  1.5  2.0  3.0
%       T [C]   : 260   200  170  155  130  100
%   Das Ergebnis wird auf 260 C begrenzt (Ende des Messbereichs).
%   Ohne Druckaufbau (pMax <= 0) gibt es kein Ergebnis -> NaN.
%
%   Beispiele:  boilingPoint(1.0)  -> 190
%               boilingPoint(1.2)  -> 170
%               boilingPoint(0.21) -> 260 (>= 260, Messbereichsende)

    if nargin < 2
        resultCorr = 200;
    end

    Tk = [260 200 170 155 130 100];
    Pk = [0.75 0.9 1.2 1.5 2.0 3.0];

    bp = NaN(size(pMax));
    for k = 1:numel(pMax)
        x = pMax(k);
        if ~(x > 0)
            continue;                       % kein Druckaufbau -> kein Ergebnis
        end
        if     x <= 0.9, i = 1;
        elseif x <= 1.2, i = 2;
        elseif x <= 1.5, i = 3;
        elseif x <= 2.0, i = 4;
        else,            i = 5;             % oberhalb 2 bar: Gerade 2..3 bar verlaengert
        end
        v = Tk(i) + (Tk(i+1) - Tk(i)) * (x - Pk(i)) / (Pk(i+1) - Pk(i));
        v = v + resultCorr - 200;           % Ergebniskorrektur (Kalibrierparameter)
        bp(k) = max(min(v, 260), 0);        % Messbereich 0 ... 260 C
    end
end
