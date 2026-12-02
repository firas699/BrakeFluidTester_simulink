function [code, text] = rateFluid(bpDisplay)
%RATEFLUID  Bewertung der Bremsfluessigkeit nach dem angezeigten Siedepunkt.
%
%   Siedepunkt          Druck (ca.)    Bewertung          code
%   >= 250 C            bis ~0.8 bar   sehr gut            1
%   170 ... 249 C       bis 1.2 bar    gut                 2
%   unter 170 C         ueber 1.2 bar  Wechsel             3
%   kein Ergebnis       -              -                   0
%
%   170 C entspricht genau 1.2 bar auf der Kennlinie (Wechselpunkt).
%   Die Grenzen stehen in ratingCode.m.

    code  = ratingCode(bpDisplay);
    names = {'-', 'sehr gut', 'gut', 'Wechsel'};
    text  = names{code + 1};
end
