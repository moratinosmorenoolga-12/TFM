%% RASTER SCAN COMPRESSION ANALYSIS
% Applies raster scan (2D->1D) + LZ77-based compression to .tif images
% Computes CID for each image subtracting the compressed background size

%RESUMEN SIMPLE:
%1-Lee la imagen .tif y la binariza (píxel blanco = 1, negro = 0)
%2-La convierte a una secuencia 1D leyendo fila por fila (raster scan)
%3-La guarda en disco como archivo binario .bin
%4-Comprime ese .bin con zip y mide cuántos bytes ocupa
%5-Resta el tamaño comprimido del fondo (imagen vacía sin puntos)
%6-Divide por L para obtener el CID

clear; clc;

%% ---- CONFIGURATION ----
base_dir   = '/MATLAB Drive/TFM/Proceso generacion imágenes';
N_values   = [200, 500, 1000, 5000];
output_dir = fullfile('/MATLAB Drive/TFM/Raster scan', 'results_raster');
if ~exist(output_dir, 'dir'), mkdir(output_dir); end

%% ---- Y AXIS CONFIGURATION PER N ----
% Each row: [y_min, y_max, y_step]
% N=200:  0 to 3e-3,  step 0.5e-3
% N=500:  0 to 8e-3,  step 1e-3
% N=1000: 0 to 0.014, step 0.002
% N=5000: 0 to 0.05,  step 0.01
yaxis_config = [0,  3e-3,  0.5e-3;
                0,  8e-3,  1e-3;
                0,  0.014, 0.002;
                0,  0.05,  0.01];

%% ---- MAIN LOOP ----
results = table('Size', [0 7], ...
    'VariableTypes', {'double','string','double','double','double','double','double'}, ...
    'VariableNames', {'N','ImageName','L','L_compressed','L_fondo_compressed', ...
                      'L_corrected','CID'});

for n_idx = 1:length(N_values)
    N = N_values(n_idx);
    folder_name = sprintf('imagenes_N%d', N);
    folder_path = fullfile(base_dir, folder_name);

    if ~exist(folder_path, 'dir')
        warning('Folder not found: %s — skipping.', folder_path);
        continue;
    end

    fprintf('\n========== N = %d ==========\n', N);

    out_sub = fullfile(output_dir, folder_name);
    if ~exist(out_sub, 'dir'), mkdir(out_sub); end

    %% STEP 1 — Process fondo.tif FIRST
    fondo_path = fullfile(folder_path, 'fondo.tif');
    if ~exist(fondo_path, 'file')
        warning('fondo.tif not found in %s — skipping N=%d.', folder_path, N);
        continue;
    end

    [L_fondo, L_fondo_compressed] = compress_raster(fondo_path, out_sub, 'fondo');
    fprintf('  [FONDO] L = %d bits | L_zip = %d bits\n', L_fondo, L_fondo_compressed);

    CID_fondo = L_fondo_compressed / L_fondo;
    results(end+1, :) = {N, "fondo", L_fondo, L_fondo_compressed, ...
                          L_fondo_compressed, L_fondo_compressed, CID_fondo};

    %% STEP 2 — Process all other .tif files
    tif_files = dir(fullfile(folder_path, '*.tif'));

    for f_idx = 1:length(tif_files)
        fname = tif_files(f_idx).name;
        if strcmp(fname, 'fondo.tif'), continue; end

        img_label = fname(1:end-4);
        fprintf('  Processing: %s\n', fname);
        fpath = fullfile(folder_path, fname);

        [L, L_compressed] = compress_raster(fpath, out_sub, img_label);

        L_corrected = L_compressed - L_fondo_compressed;
        CID_val     = L_corrected / L;

        fprintf('    L = %d bits | L_zip = %d bits | L_fondo = %d bits | L_corr = %d bits | CID = %.6f\n', ...
                 L, L_compressed, L_fondo_compressed, L_corrected, CID_val);

        results(end+1, :) = {N, string(img_label), L, L_compressed, ...
                              L_fondo_compressed, L_corrected, CID_val};
    end
end

%% ---- SAVE RESULTS ----
csv_path = fullfile(output_dir, 'CID_raster_results.csv');
mat_path = fullfile(output_dir, 'CID_raster_results.mat');
writetable(results, csv_path);
save(mat_path, 'results');
fprintf('\n\nDone. Results saved to:\n  %s\n  %s\n', csv_path, mat_path);

%% ---- PLOT: CID vs M for each N ----
figure('Name', 'CID Raster Scan', 'NumberTitle', 'off');
colors = lines(length(N_values));

for n_idx = 1:length(N_values)
    N    = N_values(n_idx);
    mask = results.N == N;
    sub_tbl = results(mask, :);

    is_fondo = strcmp(sub_tbl.ImageName, 'fondo');
    is_aleat = strcmp(sub_tbl.ImageName, 'aleatoria');
    is_red   = strcmp(sub_tbl.ImageName, 'red');
    is_inter = ~is_fondo & ~is_aleat & ~is_red;

    inter_names = sub_tbl.ImageName(is_inter);
    inter_CID   = sub_tbl.CID(is_inter);

    M_vals = zeros(size(inter_names));
    for k = 1:length(inter_names)
        tokens = regexp(inter_names{k}, 'intermedia_M(\d+)', 'tokens');
        if ~isempty(tokens)
            M_vals(k) = str2double(tokens{1}{1});
        end
    end

    [M_vals, sort_idx] = sort(M_vals);
    inter_CID = inter_CID(sort_idx);

    subplot(2, 2, n_idx);
    hold on;

    plot(M_vals, inter_CID, 'o-', 'Color', colors(n_idx,:), ...
         'LineWidth', 1, 'MarkerFaceColor', colors(n_idx,:));

    if any(is_aleat)
        yline(sub_tbl.CID(is_aleat), '--r', 'Aleatoria', ...
              'LabelHorizontalAlignment', 'left', 'FontSize', 7);
    end
    if any(is_red)
        yline(sub_tbl.CID(is_red), '--b', 'Red', ...
              'LabelHorizontalAlignment', 'left', 'FontSize', 7);
    end

    xlabel('M (subgroups)', 'FontSize', 8);
    ylabel('CID', 'FontSize', 8);
    title(sprintf('N = %d | Raster Scan', N), 'FontSize', 9);
    set(gca, 'XScale', 'log');
    tick_idx = round(linspace(1, length(M_vals), min(6, length(M_vals))));
    xticks(M_vals(tick_idx));
    xticklabels(arrayfun(@(x) num2str(x), M_vals(tick_idx), 'UniformOutput', false));
    xtickangle(0);
    grid on;

    % Apply Y axis configuration for this N
    y_min  = yaxis_config(n_idx, 1);
    y_max  = yaxis_config(n_idx, 2);
    y_step = yaxis_config(n_idx, 3);
    ylim([y_min, y_max]);
    yticks(y_min : y_step : y_max);

    hold off;
end

sgtitle('CID', 'FontSize', 11);
saveas(gcf, fullfile(output_dir, 'CID_raster_plot.png'));

%% ========== LOCAL FUNCTIONS ==========

function [L_bits, L_compressed_bits] = compress_raster(img_path, out_dir, label)

    img = imread(img_path);
    if ~islogical(img)
        img = img > 0;
    end

    [rows, cols] = size(img);
    seq = reshape(img', 1, rows * cols);
    seq = uint8(seq);

    raw_file = fullfile(out_dir, [label '_raster.bin']);
    fid = fopen(raw_file, 'wb');
    fwrite(fid, seq, 'uint8');
    fclose(fid);

    zip_file = fullfile(out_dir, [label '_raster.zip']);
    zip(zip_file, raw_file);

    raw_info = dir(raw_file);
    zip_info = dir(zip_file);

    L_bits            = raw_info.bytes * 8;
    L_compressed_bits = zip_info.bytes * 8;
end