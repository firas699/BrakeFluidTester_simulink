function run_tests()
%RUN_TESTS  Prueft Kennlinie, Bewertung, Dampfdruck, Heizungsregler, Auswertung und Simulation.
%   Aufruf im Projektordner:  run_tests  (oder: cd tests; run_tests)

    root = fileparts(fileparts(mfilename('fullpath')));
    addpath(fullfile(root, 'src'));
    res = struct('pass', 0, 'fail', 0);

    Tk = [260 200 170 155 130 100];
    Pk = [0.75 0.9 1.2 1.5 2.0 3.0];

    % ------------------------------------------------------------------
    fprintf('\n== Kennlinie Druck -> Siedepunkt\n');
    res = check(res, displayValue(boilingPoint(0.80)) == 240, '0.80 bar -> 240 C');
    res = check(res, displayValue(boilingPoint(0.90)) == 200, '0.90 bar -> 200 C');
    res = check(res, displayValue(boilingPoint(1.00)) == 190, '1.00 bar -> 190 C');
    res = check(res, displayValue(boilingPoint(1.20)) == 170, '1.20 bar -> 170 C');
    res = check(res, displayValue(boilingPoint(1.75)) == 142, '1.75 bar -> 142 C (abgeschnitten)');
    res = check(res, displayValue(boilingPoint(2.50)) == 115, '2.50 bar -> 115 C');
    res = check(res, displayValue(boilingPoint(0.21)) == 260, '0.21 bar -> 260 C (Messbereichsende)');
    res = check(res, displayValue(boilingPoint(1.00, 210)) == 200, 'Ergebniskorrektur +10');
    res = check(res, isnan(boilingPoint(0)), 'kein Druck -> kein Ergebnis');
    ok = true;
    for k = 1:numel(Pk)
        ok = ok && abs(boilingPoint(Pk(k)) - Tk(k)) < 1e-9;
    end
    res = check(res, ok, 'Stuetzpunkte der Kennlinie werden exakt getroffen');
    bpAll = boilingPoint(0.2:0.01:4);
    res = check(res, all(diff(bpAll) <= 0), 'Kennlinie ist monoton fallend (mehr Druck -> niedrigerer Siedepunkt)');
    res = check(res, all(bpAll >= 0 & bpAll <= 260), 'Ergebnis bleibt im Messbereich 0 ... 260 C');

    % ------------------------------------------------------------------
    fprintf('\n== Umkehrung der Kennlinie\n');
    for bp = [260 250 230 200 185 170 160 140 120 100 90]
        res = check(res, abs(boilingPoint(pressureForBoilingPoint(bp)) - bp) < 1e-9, ...
                    sprintf('%d C hin und zurueck', bp));
    end
    res = check(res, isnan(pressureForBoilingPoint(NaN)), 'NaN -> NaN');

    % ------------------------------------------------------------------
    fprintf('\n== Bewertung\n');
    res = check(res, rateFluid(260) == 1, '260 C -> sehr gut');
    res = check(res, rateFluid(250) == 1, '250 C -> sehr gut');
    res = check(res, rateFluid(249) == 2, '249 C -> gut');
    res = check(res, rateFluid(170) == 2, '170 C -> gut');
    res = check(res, rateFluid(169) == 3, '169 C -> Wechsel');
    res = check(res, rateFluid(NaN) == 0, 'kein Ergebnis -> keine Bewertung');
    [c, txt] = rateFluid(169);
    res = check(res, c == 3 && strcmp(txt, 'Wechsel'), 'rateFluid liefert Code und Text');
    ok = true;
    for d = [NaN 100 169 170 249 250 260]
        ok = ok && ratingCode(d) == rateFluid(d);
    end
    res = check(res, ok, 'ratingCode (Simulink) und rateFluid (MATLAB) stimmen ueberein');

    % ------------------------------------------------------------------
    fprintf('\n== Dampfdruck (Clausius-Clapeyron)\n');
    res = check(res, abs(vapourPressure(200, 1.2, 200) - 1.2) < 1e-12, 'beim Abschaltpunkt gilt p = pEnd');
    Tv = 22:1:200;
    res = check(res, all(diff(vapourPressure(Tv, 1.2, 200)) > 0), 'Dampfdruck steigt streng monoton mit der Temperatur');
    res = check(res, vapourPressure(22, 3.0, 200) < 0.01, 'bei Raumtemperatur praktisch kein Druck (< 0.01 bar)');
    lhs = log(vapourPressure(150, 1.2, 200) / vapourPressure(100, 1.2, 200));
    rhs = 4900 * (1 / (100 + 273.15) - 1 / (150 + 273.15));
    res = check(res, abs(lhs - rhs) < 1e-9, 'ln p ist linear in 1/T (Steigung -B)');

    % ------------------------------------------------------------------
    fprintf('\n== Heizungsregler\n');
    rt = zeros(size(22:0.5:200));
    k = 0;
    for T = 22:0.5:200
        k = k + 1;
        rt(k) = heaterRate(T, 200);
    end
    res = check(res, all(diff(rt) <= 0), 'Aufheizrate sinkt mit wachsender Temperatur');
    res = check(res, all(rt >= 0.45), 'Mindestanstieg 0.45 C/s (Nachwaerme)');

    % ------------------------------------------------------------------
    fprintf('\n== Auswertung (feste Messreihe)\n');
    m.t = (0:5)'; m.T = [25 100 180 200 190 140]'; m.p = [0 0.2 0.9 1.2 1.25 1.4]';
    r = evaluateMeasurement(m);
    res = check(res, r.pMax == 1.25, 'Max.-Druck inkl. Abkuehlen >= 150 C, ohne Werte < 150 C');
    res = check(res, r.display == 167, 'Siedepunkt 167 C bei 1.25 bar (167.5 abgeschnitten)');
    res = check(res, r.rating == 3, 'Bewertung Wechsel');
    res = check(res, r.iMax == 4, 'Ende Aufheizphase erkannt');
    r2 = evaluateMeasurement(m, 210);
    res = check(res, r2.display == r.display + 10, 'Ergebniskorrektur +10 verschiebt die Anzeige um 10 C');

    % ------------------------------------------------------------------
    fprintf('\n== Simulation: Ablauf\n');
    p = defaultParams();
    p.fluidBoilingPoint = 185;
    ok = true;
    for cutoff = [150 165 185 200 230 260]
        q = p; q.cutoff = cutoff;
        mq = simulateMeasurement(q);
        ok = ok && max(mq.T) == cutoff;
    end
    res = check(res, ok, 'Abschaltpunkt wird bei jedem Abschaltpunkt (150 ... 260 C) genau erreicht und aufgezeichnet');
    m = simulateMeasurement(p);
    r = evaluateMeasurement(m, p.resultCorr);
    res = check(res, m.t(1) == 0 && m.T(1) == p.startTemp, 'Messung beginnt bei t = 0 mit der Starttemperatur');
    res = check(res, all(diff(m.t) > 0) && max(diff(m.t)) <= p.sampleTime + p.dt + 1e-9, 'Zeitraster 0.32 s (+- Rechenschritt)');
    res = check(res, m.t(r.iMax) > 100 && m.t(r.iMax) < 400, 'Aufheizzeit plausibel (100 ... 400 s)');
    res = check(res, all(diff(m.T(r.iMax:end)) <= 0), 'nach dem Abschaltpunkt nur noch Abkuehlung');
    res = check(res, m.T(end) >= p.stopBelow - 1 && m.T(end) <= p.stopBelow + 5, 'Messung endet beim Abkuehlen auf ca. 140 C');
    res = check(res, r.pMin == 0, 'Druck beginnt bei 0.00 bar');
    res = check(res, abs(r.pMax - pressureForBoilingPoint(185)) <= 0.015, 'Maximaldruck = Druck beim Abschaltpunkt (+- Aufloesung/Rauschen)');

    fprintf('\n== Simulation: Reproduzierbarkeit\n');
    m1 = simulateMeasurement(p);
    m2 = simulateMeasurement(p);
    res = check(res, isequal(m1.t, m2.t) && isequal(m1.T, m2.T) && isequal(m1.p, m2.p), 'gleicher Seed -> identische Messung');
    q = p; q.seed = p.seed + 1;
    m3 = simulateMeasurement(q);
    res = check(res, ~isequal(m1.p, m3.p), 'anderer Seed -> anderes Rauschen');
    q = p; q.noise = 0;
    m4 = simulateMeasurement(q);
    r4 = evaluateMeasurement(m4);
    res = check(res, all(diff(m4.p(1:r4.iMax)) >= 0), 'ohne Rauschen steigt der Druck beim Aufheizen monoton');

    fprintf('\n== Simulation: komplette Messung (Abschaltpunkt 200 C, Kennlinie gueltig)\n');
    for bp = [255 235 220 185 170 160 150 140]
        q = p; q.fluidBoilingPoint = bp;
        r = evaluateMeasurement(simulateMeasurement(q), q.resultCorr);
        e = r.display - bp;
        % 0.01 bar Aufloesung = bis zu 4 C im steilen Kennlinienbereich, Rauschen bis ca. 1 C mehr
        res = check(res, e >= -1 && e <= 6, sprintf('[%d C] Ergebnis %s C (Abweichung %+d C, erlaubt -1 ... +6)', bp, r.displayText, e));
        res = check(res, r.rating == ratingCode(bp), sprintf('[%d C] Bewertung %s', bp, r.ratingText));
    end

    fprintf('\nErgebnis: %d bestanden, %d fehlgeschlagen\n', res.pass, res.fail);
    if res.fail > 0, error('Tests fehlgeschlagen'); end
end

% =====================================================================
function res = check(res, cond, name)
    if all(cond(:))
        res.pass = res.pass + 1;
        fprintf('  [OK]     %s\n', name);
    else
        res.fail = res.fail + 1;
        fprintf(2, '  [FEHLER] %s\n', name);
    end
end
