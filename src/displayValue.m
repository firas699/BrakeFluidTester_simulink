function d = displayValue(bp)
%DISPLAYVALUE  Siedepunkt wie auf der Geraeteanzeige: ganze Grad, Nachkommastellen abgeschnitten.
%
%   d = displayValue(boilingPoint(1.75))   -> 142   (142.5 wird abgeschnitten)
%
%   Kleine Gleitkommafehler (z. B. 189.99999999 statt 190) werden vorher
%   auf 1e-6 gerundet, damit 1.0 bar wirklich 190 C ergibt.

    d = fix(round(bp * 1e6) / 1e6);
end
