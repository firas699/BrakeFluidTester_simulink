function code = ratingCode(bpDisplay)
%RATINGCODE  Bewertungscode nach dem angezeigten Siedepunkt (einzige Stelle der Grenzen).
%
%   Siedepunkt          Bewertung          code
%   >= 250 C            sehr gut            1
%   170 ... 249 C       gut                 2
%   unter 170 C         Wechsel             3
%   kein Ergebnis       -                   0
%
%   Wird von rateFluid.m und vom Simulink-Block "Auswertung" benutzt,
%   damit die Grenzen nirgends doppelt gepflegt werden muessen.

    if isnan(bpDisplay)
        code = 0;
    elseif bpDisplay >= 250
        code = 1;
    elseif bpDisplay >= 170
        code = 2;
    else
        code = 3;
    end
end
