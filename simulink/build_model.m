function mdl = build_model()
%BUILD_MODEL  Erzeugt das Simulink-Modell "BrakeFluidTester.slx" per Skript.
%
%   Aufbau (von links nach rechts):
%
%     [Abschaltpunkt] --+--> [Heizungsregler] --> [Temperatur (Integrator)] --+--> T
%                       |          ^                                          |
%                       |          +------------------------------------------+
%                       |
%                       +--> [Dampfdruck] <-- T,  [pEnd]
%                                 |
%                                 v
%                           [Auswertung] --> pMax, Siedepunkt, Bewertung
%
%     [Messende]: T >= Abschaltpunkt  -->  [Stop Simulation]
%
%   Parameter kommen aus dem Base-Workspace (siehe run_simulink.m):
%       cutoff, startTemp, pEnd, resultCorr
%
%   Solver: Fixed-step ode1 (explizites Euler, 0.05 s) - dieselbe Diskretisierung
%   wie simulateMeasurement.m; die Aufheizrate ist abschnittsweise konstant,
%   ein Verfahren hoeherer Ordnung bringt hier keinen Genauigkeitsgewinn.

    mdl = 'BrakeFluidTester';
    here = fileparts(mfilename('fullpath'));
    if bdIsLoaded(mdl), close_system(mdl, 0); end
    if exist(fullfile(here, [mdl '.slx']), 'file'), delete(fullfile(here, [mdl '.slx'])); end

    new_system(mdl);
    open_system(mdl);
    set_param(mdl, 'SolverType', 'Fixed-step', 'Solver', 'ode1', 'FixedStep', '0.05', ...
                   'StopTime', '1200', 'SaveTime', 'on', 'TimeSaveName', 'tout', ...
                   'ReturnWorkspaceOutputs', 'on');

    % ------------------------------------------------------------ Bloecke
    add_block('simulink/Sources/Constant', [mdl '/Abschaltpunkt'], 'Value', 'cutoff', 'Position', [40 100 100 130]);
    add_block('simulink/Sources/Constant', [mdl '/pEnd'],          'Value', 'pEnd',   'Position', [40 260 100 290]);
    add_block('simulink/Sources/Constant', [mdl '/Ergebniskorrektur'], 'Value', 'resultCorr', 'Position', [420 320 480 350]);

    add_block('simulink/User-Defined Functions/MATLAB Function', [mdl '/Heizungsregler'], 'Position', [180 80 300 150]);
    setScript([mdl '/Heizungsregler'], { ...
        'function rate = Heizungsregler(T, cutoff)', ...
        '% Aufheizrate [C/s] abhaengig vom Abstand zum Abschaltpunkt', ...
        'rate = heaterRate(T, cutoff);', ...
        'end'});

    add_block('simulink/Continuous/Integrator', [mdl '/Temperatur'], ...
              'InitialCondition', 'startTemp', 'Position', [360 95 400 135]);

    add_block('simulink/User-Defined Functions/MATLAB Function', [mdl '/Dampfdruck'], 'Position', [180 220 300 300]);
    setScript([mdl '/Dampfdruck'], { ...
        'function p = Dampfdruck(T, pEnd, cutoff)', ...
        '% Dampfdruck im Messrohr [bar]', ...
        'p = vapourPressure(T, pEnd, cutoff);', ...
        'end'});

    add_block('simulink/User-Defined Functions/MATLAB Function', [mdl '/Auswertung'], 'Position', [560 220 700 340]);
    setScript([mdl '/Auswertung'], { ...
        'function [pMax, bp, rating] = Auswertung(p, resultCorr)', ...
        '% Maximaldruck merken, daraus Siedepunkt und Bewertung', ...
        '%   rating: 1 = sehr gut, 2 = gut, 3 = Wechsel, 0 = kein Ergebnis', ...
        'persistent pm', ...
        'if isempty(pm), pm = 0; end', ...
        'pm = max(pm, p);', ...
        'pMax = pm;', ...
        'bp = boilingPoint(pMax, resultCorr);', ...
        'd = displayValue(bp);', ...
        'rating = ratingCode(d);', ...
        'end'});

    add_block('simulink/Logic and Bit Operations/Relational Operator', [mdl '/Messende'], ...
              'Operator', '>=', 'Position', [560 90 600 130]);
    add_block('simulink/Sinks/Stop Simulation', [mdl '/Stop'], 'Position', [660 95 690 125]);

    add_block('simulink/Sinks/Scope', [mdl '/Verlauf'], 'NumInputPorts', '2', 'Position', [860 60 900 140]);

    toWs(mdl, 'T_log',    'T_out',    [860 170 940 190]);
    toWs(mdl, 'p_log',    'p_out',    [860 210 940 230]);
    toWs(mdl, 'pMax_log', 'pMax_out', [860 250 940 270]);
    toWs(mdl, 'bp_log',   'bp_out',   [860 290 940 310]);
    toWs(mdl, 'rating_log', 'rating_out', [860 330 940 350]);

    % ------------------------------------------------------------ Verbindungen
    add_line(mdl, 'Abschaltpunkt/1', 'Heizungsregler/2', 'autorouting', 'on');
    add_line(mdl, 'Heizungsregler/1', 'Temperatur/1',     'autorouting', 'on');
    add_line(mdl, 'Temperatur/1',     'Heizungsregler/1', 'autorouting', 'on');

    add_line(mdl, 'Temperatur/1',     'Dampfdruck/1',     'autorouting', 'on');
    add_line(mdl, 'pEnd/1',           'Dampfdruck/2',     'autorouting', 'on');
    add_line(mdl, 'Abschaltpunkt/1',  'Dampfdruck/3',     'autorouting', 'on');

    add_line(mdl, 'Dampfdruck/1',        'Auswertung/1',  'autorouting', 'on');
    add_line(mdl, 'Ergebniskorrektur/1', 'Auswertung/2',  'autorouting', 'on');

    add_line(mdl, 'Temperatur/1',     'Messende/1',       'autorouting', 'on');
    add_line(mdl, 'Abschaltpunkt/1',  'Messende/2',       'autorouting', 'on');
    add_line(mdl, 'Messende/1',       'Stop/1',           'autorouting', 'on');

    add_line(mdl, 'Temperatur/1',     'Verlauf/1',        'autorouting', 'on');
    add_line(mdl, 'Dampfdruck/1',     'Verlauf/2',        'autorouting', 'on');
    add_line(mdl, 'Temperatur/1',     'T_log/1',          'autorouting', 'on');
    add_line(mdl, 'Dampfdruck/1',     'p_log/1',          'autorouting', 'on');
    add_line(mdl, 'Auswertung/1',     'pMax_log/1',       'autorouting', 'on');
    add_line(mdl, 'Auswertung/2',     'bp_log/1',         'autorouting', 'on');
    add_line(mdl, 'Auswertung/3',     'rating_log/1',     'autorouting', 'on');

    % Signalnamen fuer Uebersicht
    nameSignal(mdl, 'Temperatur', 'T [C]');
    nameSignal(mdl, 'Dampfdruck', 'p [bar]');

    save_system(mdl, fullfile(here, [mdl '.slx']));
    fprintf('Modell erstellt: %s\n', fullfile(here, [mdl '.slx']));
end

% =====================================================================
function setScript(blockPath, lines)
    % Code eines MATLAB-Function-Blocks setzen
    rt = sfroot;
    ch = rt.find('-isa', 'Stateflow.EMChart', 'Path', blockPath);
    ch.Script = strjoin(lines, newline);
end

function toWs(mdl, name, var, pos)
    add_block('simulink/Sinks/To Workspace', [mdl '/' name], 'VariableName', var, ...
              'SaveFormat', 'Array', 'Position', pos);
end

function nameSignal(mdl, block, label)
    ph = get_param([mdl '/' block], 'PortHandles');
    ln = get_param(ph.Outport(1), 'Line');
    set_param(ln, 'Name', label);
end
