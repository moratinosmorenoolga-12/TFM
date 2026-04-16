%% COMPARISON PLOT: Hilbert scan vs Raster scan CID
% Loads both CSV files and plots CID vs M for each N side by side

clear; clc;

%% ---- CONFIGURATION ----
path_hilbert = '/MATLAB Drive/TFM/Proceso generacion imágenes/CID.csv';
path_raster  = '/MATLAB Drive/TFM/Raster scan/results_raster/CID_raster_results.csv';
output_dir   = '/MATLAB Drive/TFM/Raster scan';

N_values  = [200, 500, 1000, 5000];
col_names = {'N200', 'N500', 'N1000', 'N5000'};

%% ---- LOAD DATA ----
hilbert_tbl = readtable(path_hilbert, 'ReadRowNames', true);
raster_tbl  = readtable(path_raster);

%% ---- Y AXIS CONFIGURATION PER N ----
% [y_min, y_max, y_step]
yaxis_config = [0,  3e-3,  0.5e-3;
                0,  8e-3,  1e-3;
                0,  0.014, 0.002;
                0,  0.05,  0.01];

%% ---- HELPER: extract M value from image name ----
function M = parse_M(name)
    tokens = regexp(name, 'intermedia_M(\d+)', 'tokens');
    if ~isempty(tokens)
        M = str2double(tokens{1}{1});
    else
        M = NaN;
    end
end

%% ---- PLOT: 4 subplots, one per N ----
%% Each subplot shows Hilbert and Raster CID vs M
figure('Name', 'Hilbert vs Raster CID', 'NumberTitle', 'off', ...
       'Position', [100, 100, 1200, 900]);

color_hilbert = [0.0, 0.45, 0.70];   % blue
color_raster  = [0.85, 0.33, 0.10];  % orange

for n_idx = 1:length(N_values)
    N   = N_values(n_idx);
    col = col_names{n_idx};

    %% --- HILBERT DATA ---
    row_names = hilbert_tbl.Properties.RowNames;

    % Intermediate images
    M_hilbert   = [];
    CID_hilbert = [];
    for r = 1:length(row_names)
        name = row_names{r};
        M = parse_M(name);
        if ~isnan(M) && ~isnan(hilbert_tbl{name, col})
            M_hilbert(end+1)   = M;
            CID_hilbert(end+1) = hilbert_tbl{name, col};
        end
    end
    [M_hilbert, idx] = sort(M_hilbert);
    CID_hilbert = CID_hilbert(idx);

    % Reference values
    CID_aleat_H = hilbert_tbl{'aleatoria.tif', col};
    CID_red_H   = hilbert_tbl{'red.tif', col};

    %% --- RASTER DATA ---
    mask_N = raster_tbl.N == N;

    % Intermediate images
    mask_inter = mask_N & ...
                 ~strcmp(raster_tbl.ImageName, 'fondo') & ...
                 ~strcmp(raster_tbl.ImageName, 'aleatoria') & ...
                 ~strcmp(raster_tbl.ImageName, 'red');

    inter_sub = raster_tbl(mask_inter, :);
    M_raster   = zeros(height(inter_sub), 1);
    for k = 1:height(inter_sub)
        M_raster(k) = parse_M(char(inter_sub.ImageName(k)));
    end
    [M_raster, idx] = sort(M_raster);
    inter_sub = inter_sub(idx, :);
    CID_raster = inter_sub.CID;

    % Reference values
    CID_aleat_R = raster_tbl.CID(mask_N & strcmp(raster_tbl.ImageName, 'aleatoria'));
    CID_red_R   = raster_tbl.CID(mask_N & strcmp(raster_tbl.ImageName, 'red'));

    %% --- SUBPLOT ---
    subplot(2, 2, n_idx);
    hold on;

    % Hilbert intermediates
    plot(M_hilbert, CID_hilbert, 'o-', ...
         'Color', color_hilbert, ...
         'LineWidth', 1.5, ...
         'MarkerFaceColor', color_hilbert, ...
         'MarkerSize', 6, ...
         'DisplayName', 'Hilbert scan');

    % Raster intermediates
    plot(M_raster, CID_raster, 's--', ...
         'Color', color_raster, ...
         'LineWidth', 1.5, ...
         'MarkerFaceColor', color_raster, ...
         'MarkerSize', 6, ...
         'DisplayName', 'Raster scan');

    % Reference lines: aleatoria
    yline(CID_aleat_H, '-', 'Color', [color_hilbert, 0.6], ...
          'LineWidth', 1.2, 'HandleVisibility', 'off');
    yline(CID_aleat_R, '-', 'Color', [color_raster,  0.6], ...
          'LineWidth', 1.2, 'HandleVisibility', 'off');

    % Reference lines: red
    yline(CID_red_H, ':', 'Color', [color_hilbert, 0.6], ...
          'LineWidth', 1.2, 'HandleVisibility', 'off');
    yline(CID_red_R, ':', 'Color', [color_raster,  0.6], ...
          'LineWidth', 1.2, 'HandleVisibility', 'off');

    % Annotations for reference lines
    text(M_hilbert(end), CID_aleat_H, ' Aleat H', ...
         'FontSize', 6, 'Color', color_hilbert, 'VerticalAlignment', 'bottom');
    text(M_raster(end),  CID_aleat_R, ' Aleat R', ...
         'FontSize', 6, 'Color', color_raster,  'VerticalAlignment', 'top');
    text(M_hilbert(1),   CID_red_H,   ' Red H', ...
         'FontSize', 6, 'Color', color_hilbert, 'VerticalAlignment', 'bottom');
    text(M_raster(1),    CID_red_R,   ' Red R', ...
         'FontSize', 6, 'Color', color_raster,  'VerticalAlignment', 'top');

    % Axes
    xlabel('M (subgroups)', 'FontSize', 9);
    ylabel('CID', 'FontSize', 9);
    title(sprintf('N = %d', N), 'FontSize', 10, 'FontWeight', 'bold');
    legend('Location', 'northwest', 'FontSize', 8);
    set(gca, 'XScale', 'log');

    % X ticks: union of both M arrays
    all_M = unique([M_hilbert, M_raster']);
    tick_idx = round(linspace(1, length(all_M), min(8, length(all_M))));
    xticks(all_M(tick_idx));
    xticklabels(arrayfun(@num2str, all_M(tick_idx), 'UniformOutput', false));
    xtickangle(0);

    % Y axis
    ylim([yaxis_config(n_idx,1), yaxis_config(n_idx,2)]);
    yticks(yaxis_config(n_idx,1) : yaxis_config(n_idx,3) : yaxis_config(n_idx,2));

    grid on;
    hold off;
end

sgtitle('CID vs M — Hilbert scan vs Raster scan', 'FontSize', 13, 'FontWeight', 'bold');
saveas(gcf, fullfile(output_dir, 'CID_hilbert_vs_raster.png'));
fprintf('Plot saved to: %s\n', fullfile(output_dir, 'CID_hilbert_vs_raster.png'));