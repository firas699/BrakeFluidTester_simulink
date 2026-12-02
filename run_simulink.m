%RUN_SIMULINK  Messung mit dem Simulink-Modell simulieren und auswerten.
%
%   1. Pfade setzen, Parameter laden
%   2. Modell bauen (falls nicht vorhanden oder aelter als build_model.m)
%   3. Simulieren bis zum Abschaltpunkt
%   4. Ergebnis aus Simulink mit der MATLAB-Simulation (ohne Rauschen) vergleichen
%   5. Diagramme anzeigen (und als PDF speichern)

clear; clc;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'src'), fullfile(root, 'simulink'));

% ---------------- Simulink vorhanden?
if isempty(ver('simulink'))
    error('run_simulink:keinSimulink', ...
        ['Simulink ist nicht installiert.\n' ...
         'Installation: HOME > Add-Ons > Get Add-Ons > "Simulink", danach MATLAB neu starten.\n' ...
         'Ohne Simulink: run_demo (gleiche Messung in reinem MATLAB) und alle_diagramme verwenden.']);
end

% ---------------- Parameter (hier anpassen)
p = defaultParams();
p.fluidBoilingPoint = 185;      % simulierte Fluessigkeit [C]
p.cutoff            = 200;      % Abschaltpunkt [C]
p.resultCorr        = 200;      % Ergebniskorrektur

% Werte fuer die Constant-Bloecke im Modell (Base-Workspace)
cutoff     = p.cutoff;                                   %#ok<NASGU>
startTemp  = p.startTemp;                                %#ok<NASGU>
pEnd       = pressureForBoilingPoint(p.fluidBoilingPoint); %#ok<NASGU>
resultCorr = p.resultCorr;                               %#ok<NASGU>

% ---------------- Modell bauen (bei Bedarf) und simulieren
mdl     = 'BrakeFluidTester';
slxFile = fullfile(root, 'simulink', [mdl '.slx']);
srcInfo = dir(fullfile(root, 'simulink', 'build_model.m'));
slxInfo = dir(slxFile);
if isempty(slxInfo) || slxInfo.datenum < srcInfo.datenum
    build_model();                                       % Modell fehlt oder ist veraltet
end
load_system(slxFile);
out = sim(mdl);

t    = out.tout;
T    = out.get('T_out');
pr   = out.get('p_out');
bpSL = out.get('bp_out');
rSL  = out.get('rating_out');
close_system(mdl, 0);

% ---------------- wie das Geraet abtasten (0.32 s, 1 C, 0.01 bar)
ts  = (0:p.sampleTime:t(end))';
if ts(end) < t(end), ts(end+1,1) = t(end); end   % letzten Punkt (Abschaltpunkt) nicht verpassen
m.t = ts;
m.T = floor(interp1(t, T,  ts));
m.p = floor(interp1(t, pr, ts) / 0.01 + 1e-9) * 0.01;
m.heater = true(size(ts));

r = evaluateMeasurement(m, p.resultCorr);

% ---------------- Ergebnis
fprintf('\n=== Simulink-Messung ===\n');
fprintf('Simulierte Fluessigkeit : %d C\n', p.fluidBoilingPoint);
fprintf('Abschaltpunkt           : %d C nach %.1f s\n', p.cutoff, t(end));
fprintf('Max. Druck              : %.2f bar\n', r.pMax);
fprintf('Siedepunkt (Simulink)   : %.1f C   (Bewertung-Code %d)\n', bpSL(end), rSL(end));
fprintf('Siedepunkt (Anzeige)    : %s C  -> %s\n', r.displayText, r.ratingText);

% ---------------- Gegenprobe: gleiche Messung in reinem MATLAB, ohne Rauschen
q = p;  q.noise = 0;
mm = simulateMeasurement(q);
rr = evaluateMeasurement(mm, q.resultCorr);
tHeat = mm.t(rr.iMax);                                   % Aufheizzeit der MATLAB-Simulation
fprintf('\n--- Gegenprobe mit simulateMeasurement (ohne Rauschen) ---\n');
fprintf('Aufheizzeit  Simulink %.2f s | MATLAB %.2f s\n', t(end), tHeat);
fprintf('Anzeige      Simulink %s C | MATLAB %s C\n', r.displayText, rr.displayText);
if abs(t(end) - tHeat) < 0.5 && r.display == rr.display
    fprintf('Ergebnis: Simulink und MATLAB stimmen ueberein.\n');
else
    warning('run_simulink:abweichung', ...
        'Simulink und MATLAB-Simulation weichen voneinander ab - Modell bzw. build_model pruefen.');
end

plotMeasurement(m, r, fullfile(root, 'ausgabe'));
