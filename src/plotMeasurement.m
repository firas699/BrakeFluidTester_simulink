function figs = plotMeasurement(m, r, pdfFolder)
%PLOTMEASUREMENT  Zwei Diagramme wie der Messausdruck:
%   1) Druck ueber Temperatur (Aufheizphase)
%   2) Zeitverlauf von Temperatur und Druck
%
%   figs = plotMeasurement(m, r)              % nur anzeigen
%   figs = plotMeasurement(m, r, 'ausgabe')   % zusaetzlich als PDF speichern

    if nargin < 3, pdfFolder = ''; end
    deg = char(176);                                   % Gradzeichen
    stamp = datestr(now, 'dd.mm.yyyy   HH:MM');        %#ok<TNOW1,DATST>

    % ---------- Datenblock (wie Geraeteausdruck)
    left = { ...
        sprintf('Druck min       : %.2f bar', r.pMin), ...
        sprintf('Druck max       : %.2f bar', r.pMax), ...
        sprintf('Temp min        : %d %sC', r.TMin, deg), ...
        sprintf('Temp max        : %d %sC', r.TMax, deg), ...
        sprintf('Siedetemperatur : %s %sC', r.displayText, deg), ...
        sprintf('Bewertung       : %s', r.ratingText)};
    right = { ...
        stamp, ...
        sprintf('Delta Druck     : %.2f bar', r.dp), ...
        sprintf('Delta Temp      : %d %sC', r.dT, deg), ...
        sprintf('Delta D/T       : %.1f %sC/bar', r.dTdp, deg)};

    % ---------- 1) Druck ueber Temperatur
    f1 = newPage('Druck ueber Temperatur', [0.08 0.10 0.88 0.78]);
    h = 1:r.iMax;                                      % nur Aufheizphase
    plot(m.T(h), m.p(h), 'k-', 'LineWidth', 1.8);
    ax = gca;
    xMax = max(r.TMax, r.TMin + 10);
    yMax = max(r.pMax, 0.01);
    xlim([r.TMin xMax]);  ylim([0 yMax]);
    xticks(linspace(r.TMin, xMax, 7));
    yticks(linspace(0, yMax, 5));
    xtickformat(['%.0f' deg 'C']);  ytickformat('%.2f bar');
    styleAxes(ax);
    xlabel(['Temperatur [' deg 'C]']);
    dataBlock(ax, left, right, 'inside');

    % ---------- 2) Zeitverlauf
    f2 = newPage('Zeitverlauf', [0.08 0.10 0.84 0.56]);
    yyaxis left
    plot(m.t, m.T, '-', 'Color', [0.78 0.24 0.08], 'LineWidth', 1.8);
    ylabel(['Temperatur [' deg 'C]']);
    ylim([0 max(50, ceil(r.TMax / 50) * 50)]);
    yyaxis right
    plot(m.t, m.p, '-', 'Color', [0 0.27 0.67], 'LineWidth', 1.8);
    ylabel('Druck [bar]');
    ylim([0 max(0.25, ceil(r.pMax / 0.25) * 0.25)]);
    ax = gca;
    ax.YAxis(1).Color = [0.78 0.24 0.08];
    ax.YAxis(2).Color = [0 0.27 0.67];
    xlim([0 m.t(end)]);
    styleAxes(ax);
    xlabel('Zeit [s]');
    legend({'Temperatur', 'Druck'}, 'Location', 'southeast');
    dataBlock(ax, left, right, 'above');

    figs = [f1 f2];

    % ---------- PDF-Export
    if ~isempty(pdfFolder)
        if ~exist(pdfFolder, 'dir'), mkdir(pdfFolder); end
        base = ['Messung_' datestr(now, 'yyyy-mm-dd_HHMM')];  %#ok<TNOW1,DATST>
        savePdf(f1, fullfile(pdfFolder, [base '_Druck-Temperatur.pdf']));
        savePdf(f2, fullfile(pdfFolder, [base '_Zeitverlauf.pdf']));
    end
end

% =====================================================================
function f = newPage(name, axPos)
    f = figure('Name', name, 'Color', 'w', 'Units', 'centimeters', ...
               'Position', [2 2 29.7 21], ...               % A4 quer
               'PaperOrientation', 'landscape', 'PaperType', 'a4', ...
               'PaperUnits', 'normalized', 'PaperPosition', [0 0 1 1]);
    % Titelzeile oben auf der Seite
    annotation(f, 'textbox', [0.06 0.92 0.9 0.06], 'String', ['Bremsfluessigkeitstester  -  ' name], ...
               'EdgeColor', 'none', 'FontName', 'Arial', 'FontWeight', 'bold', 'FontSize', 14);
    annotation(f, 'line', [0.06 0.96], [0.92 0.92], 'Color', [0.5 0.5 0.5]);
    axes('Position', axPos);
end

function styleAxes(ax)
    ax.FontName = 'Courier New';
    ax.FontWeight = 'bold';
    ax.FontSize = 10;
    ax.Box = 'on';
    ax.LineWidth = 1;
    grid(ax, 'on');
    ax.GridLineStyle = '--';
    ax.GridAlpha = 0.25;
end

function dataBlock(ax, left, right, where)
    % Texte als Block in Courier (spaltengenau ausgerichtet)
    opts = {'Units', 'normalized', 'FontName', 'Courier New', 'FontWeight', 'bold', ...
            'FontSize', 11, 'VerticalAlignment', 'top', 'Interpreter', 'none', ...
            'BackgroundColor', 'w', 'Margin', 4};
    if strcmp(where, 'inside')
        y = 0.97;                       % oben links im Diagramm (dort ist die p/T-Kurve leer)
    else
        y = 1.40;                       % oberhalb des Diagramms (Achse liegt dafuer tiefer)
    end
    text(ax, 0.02, y, left,  opts{:});
    text(ax, 0.50, y, right, opts{:});
end

function savePdf(f, file)
    if exist('exportgraphics', 'file') == 2                 % ab R2020a: Vektor-PDF
        exportgraphics(f, file, 'ContentType', 'vector');
    else
        print(f, file, '-dpdf', '-painters');
    end
    fprintf('PDF gespeichert: %s\n', file);
end
