function r = evaluateMeasurement(m, resultCorr)
%EVALUATEMEASUREMENT  Auswertung einer Messung (m.t, m.T, m.p).
%
%   r = evaluateMeasurement(m)            % Ergebniskorrektur 200
%   r = evaluateMeasurement(m, resultCorr)
%
%   Maximaldruck wie beim Geraet: waehrend des Aufheizens und beim
%   Abkuehlen, solange die Temperatur noch >= 150 C ist.

    if nargin < 2, resultCorr = 200; end

    [r.TMax, iMax] = max(m.T);
    k = (1:numel(m.T))';
    use = (k <= iMax) | (m.T >= 150);

    r.iMax  = iMax;                       % Ende der Aufheizphase (fuer p/T-Diagramm)
    r.TMin  = min(m.T);
    r.pMin  = min(m.p);
    r.pMax  = max(m.p(use));
    r.dT    = r.TMax - r.TMin;
    r.dp    = r.pMax - r.pMin;
    if r.dp > 0.001
        r.dTdp = r.dT / r.dp;             % "Delta D/T" [C/bar]
    else
        r.dTdp = NaN;
    end

    r.resultCorr   = resultCorr;
    r.boilingPoint = boilingPoint(r.pMax, resultCorr);
    r.display      = displayValue(r.boilingPoint);
    r.atLimit      = r.display >= 260;    % Ende des Messbereichs -> ">= 260"
    [r.rating, r.ratingText] = rateFluid(r.display);
    r.duration     = m.t(end);

    if isnan(r.display)
        r.displayText = '-';
    elseif r.atLimit
        r.displayText = sprintf('>= %d', r.display);
    else
        r.displayText = sprintf('%d', r.display);
    end
end
