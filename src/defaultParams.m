function p = defaultParams()
%DEFAULTPARAMS  Standardparameter fuer Simulation und Auswertung.
%   Alle Werte koennen im Skript ueberschrieben werden, z. B.
%       p = defaultParams();  p.fluidBoilingPoint = 160;
%
%   Hinweis: Die Kennlinie Druck -> Siedepunkt (boilingPoint.m) ist die
%   Kalibrierkennlinie des Geraets bei Abschaltpunkt 200 C. Wird p.cutoff
%   geaendert, bleibt die Simulation in sich konsistent, die Kennlinie gilt
%   physikalisch aber nur fuer das Geraet mit diesem Abschaltpunkt.

    % --- Geraet (Kalibrierparameter)
    p.cutoff      = 200;     % Abschaltpunkt [C]: Heizung endet bei dieser Temperatur
    p.resultCorr  = 200;     % Ergebniskorrektur (200 = neutral, +10 -> +10 C)

    % --- Probe (nur Simulation)
    p.fluidBoilingPoint = 185;   % "wahrer" Siedepunkt der simulierten Fluessigkeit [C]
    p.startTemp   = 22;      % Starttemperatur [C]
    p.ambient     = 22;      % Umgebungstemperatur [C]

    % --- Abkuehlung (Luefter): dT/dt = -(coolOffset + coolSlope*(T - ambient))
    p.coolOffset  = 0.6;     % konstanter Anteil der Luefterkuehlung [C/s]
    p.coolSlope   = 0.012;   % temperaturproportionaler Anteil [1/s]

    % --- Zeitraster
    p.dt          = 0.05;    % Rechenschritt [s]
    p.sampleTime  = 0.32;    % Messwert-Raster des Geraets [s]
    p.stopBelow   = 140;     % Simulation endet beim Abkuehlen unter dieser Temperatur [C]

    % --- Messwertaufloesung wie das Geraet
    p.tempResolution     = 1;      % [C]
    p.pressureResolution = 0.01;   % [bar]

    % --- Rauschen
    p.noise = 0.006;         % Druckrauschen (Spitze-Spitze) [bar]
    p.seed  = 7;             % Zufallsstartwert -> auf jeder Plattform identische Ergebnisse
end
