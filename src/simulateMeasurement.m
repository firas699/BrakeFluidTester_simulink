function m = simulateMeasurement(p)
%SIMULATEMEASUREMENT  Zeitdiskrete Simulation einer kompletten Messung (reines MATLAB).
%
%   m = simulateMeasurement(defaultParams())
%
%   Ablauf:  Aufheizen bis zum Abschaltpunkt  ->  Abkuehlen bis p.stopBelow
%   Rueckgabe (Spaltenvektoren im Messraster p.sampleTime):
%       m.t       Zeit [s]
%       m.T       Temperatur [C]   (ganze Grad, wie das Geraet)
%       m.p       Druck [bar]      (0.01 bar Aufloesung)
%       m.heater  Heizung ein/aus
%
%   Der Messwert beim Erreichen des Abschaltpunkts wird immer aufgezeichnet,
%   auch wenn er zwischen zwei Rasterzeitpunkten liegt. Das Druckrauschen
%   kommt aus einem eigenen Zufallsgenerator (Park-Miller): Die Ergebnisse sind
%   auf jeder Plattform (MATLAB, Octave) identisch, und der globale
%   Zufallsgenerator des Benutzers bleibt unberuehrt.

    if nargin < 1, p = defaultParams(); end

    pEnd    = pressureForBoilingPoint(p.fluidBoilingPoint);
    T       = p.startTemp;
    t       = 0;
    heating = true;
    state   = mod(round(p.seed), 2147483646) + 1;      % 1 ... 2^31-2
    nMax    = ceil(3600 / p.sampleTime) + 10;
    buf     = zeros(nMax, 4);

    % Messwert bei t = 0
    n = 1;
    buf(1, :) = [0, ...
                 floor(T / p.tempResolution) * p.tempResolution, ...
                 floor(vapourPressure(T, pEnd, p.cutoff) / p.pressureResolution + 1e-9) * p.pressureResolution, ...
                 1];
    nextSample = p.sampleTime;

    while t < 3600 && n < nMax
        crossed = false;
        if heating
            [rate, duty] = heaterRate(T, p.cutoff);
            heater = mod(t, 0.4) / 0.4 < duty;          % Takten der Heizung
            T = T + rate * p.dt;
            if T >= p.cutoff                            % Abschaltpunkt erreicht
                heating = false;
                crossed = true;
            end
        else
            heater = false;
            T = T - (p.coolOffset + p.coolSlope * (T - p.ambient)) * p.dt;   % Luefter kuehlt
            if T < p.stopBelow, break; end
        end

        state = mod(16807 * state, 2147483647);         % Park-Miller (exakt in double)
        u     = state / 2147483647;                     % gleichverteilt in (0,1)
        pr    = max(vapourPressure(T, pEnd, p.cutoff) + (u - 0.5) * p.noise, 0);

        t = t + p.dt;
        if t >= nextSample || crossed                   % Messwert wie das Geraet
            n = n + 1;
            buf(n, :) = [t, ...
                         floor(T  / p.tempResolution)     * p.tempResolution, ...
                         floor(pr / p.pressureResolution + 1e-9) * p.pressureResolution, ...
                         heater];
            if t >= nextSample
                nextSample = nextSample + p.sampleTime;
            end
        end
    end

    buf = buf(1:n, :);
    m.t = buf(:, 1);
    m.T = buf(:, 2);
    m.p = buf(:, 3);
    m.heater = logical(buf(:, 4));
end
