function pr = vapourPressure(T, pEnd, cutoff)
%VAPOURPRESSURE  Dampfdruck im geschlossenen Messrohr nach Clausius-Clapeyron.
%
%   pr = vapourPressure(T, pEnd, cutoff)     T und cutoff in C, pEnd und pr in bar
%
%   Der Dampfdruck einer Fluessigkeit waechst exponentiell mit -1/T:
%
%       ln(p / pEnd) = B * (1/T_cutoff - 1/T)        (T in Kelvin)
%
%   Beim Abschaltpunkt gilt p = pEnd; pEnd haengt vom Wassergehalt
%   (= Siedepunkt) der Probe ab:  pEnd = pressureForBoilingPoint(bp).
%   B = dH_vap / R ist die effektive Verdampfungsenthalpie geteilt durch die
%   Gaskonstante; 4900 K entspricht ca. 41 kJ/mol (Wasser, dominiert den
%   Druck wasserhaltiger Bremsfluessigkeit).
%
%   Vereinfachungen: Der Druck ist ein Ueberdruck gegenueber der Umgebung;
%   die Ausdehnung der Restluft im Rohr wird nicht modelliert.
%   Die Funktion ist vektorisiert.

    B = 4900;                                                   % [K]
    pr = pEnd .* exp(B .* (1 ./ (cutoff + 273.15) - 1 ./ (T + 273.15)));
end
