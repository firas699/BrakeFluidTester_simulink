%RUN_DEMO  Komplette Messung in reinem MATLAB simulieren, auswerten und darstellen.
%   (Kein Simulink noetig.)

clear; clc;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'src'));

% ---------------- Parameter (hier anpassen)
p = defaultParams();
p.fluidBoilingPoint = 166;      % z. B. gebrauchte Fluessigkeit
p.cutoff            = 200;      % Abschaltpunkt [C]
p.resultCorr        = 200;      % Ergebniskorrektur

% ---------------- Simulation + Auswertung
m = simulateMeasurement(p);
r = evaluateMeasurement(m, p.resultCorr);

fprintf('\n=== Messung (MATLAB-Simulation) ===\n');
fprintf('Simulierte Fluessigkeit : %d C\n', p.fluidBoilingPoint);
fprintf('Temperatur              : %d -> %d C\n', r.TMin, r.TMax);
fprintf('Aufheizzeit             : %.0f s   (Gesamtdauer inkl. Abkuehlen: %.0f s)\n', m.t(r.iMax), r.duration);
fprintf('Max. Druck              : %.2f bar\n', r.pMax);
fprintf('Siedepunkt              : %s C\n', r.displayText);
fprintf('Bewertung               : %s\n', r.ratingText);
fprintf('Delta D/T               : %.1f C/bar\n', r.dTdp);

plotMeasurement(m, r, fullfile(root, 'ausgabe'));

% ---------------- Bewertung fuer mehrere Fluessigkeiten (Uebersicht)
fprintf('\n  wahrer Siedepunkt | gemessen | Bewertung\n');
for bp = [255 220 185 170 160 140]
    q = p; q.fluidBoilingPoint = bp;
    rr = evaluateMeasurement(simulateMeasurement(q), q.resultCorr);
    fprintf('  %10d C      | %6s C | %s\n', bp, rr.displayText, rr.ratingText);
end
