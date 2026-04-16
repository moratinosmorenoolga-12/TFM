clear all; close all; clc;

%% ANÁLISIS DE COMPRESIÓN CON RESTA DE FONDO Y CID NETO
%%
%% CID = (comprimido_imagen - comprimido_fondo) / original_imagen

archivos_zip = {
    'imagenes_N200.zip'
    'imagenes_N500.zip'
    'imagenes_N1000.zip'
    'imagenes_N5000.zip'
};

N_valores  = [200, 500, 1000, 5000];
M_estandar = [1, 5, 10, 20, 50, 100, 200, 500, 1000];

fprintf('=== ANÁLISIS DE COMPRESIÓN DE IMÁGENES ===\n\n');

%% -----------------------------------------------------------------------
%% PASO 1: LEER TAMAÑOS DE TODOS LOS ARCHIVOS ZIP
%% -----------------------------------------------------------------------

datos = struct('nombre_zip', {}, 'N', {}, 'imagenes', {}, ...
               'originales', {}, 'comprimidos', {});

for idx_zip = 1:length(archivos_zip)
    archivo_zip = archivos_zip{idx_zip};

    if ~exist(archivo_zip, 'file')
        error('El archivo %s no existe en el directorio actual.', archivo_zip);
    end

    fprintf('Leyendo: %s\n', archivo_zip);

    zip_file = java.util.zip.ZipFile(archivo_zip);
    entries  = zip_file.entries();

    nombres_imagenes    = {};
    tamanos_originales  = [];
    tamanos_comprimidos = [];

    while entries.hasMoreElements()
        entry = entries.nextElement();
        if ~entry.isDirectory()
            nombre_completo = char(entry.getName());
            [~, nombre_archivo, ext] = fileparts(nombre_completo);
            nombre_base = [nombre_archivo ext];

            if strcmpi(ext, '.tif')
                tamanos_originales(end+1)  = double(entry.getSize());
                tamanos_comprimidos(end+1) = double(entry.getCompressedSize());
                nombres_imagenes{end+1}    = nombre_base;
            end
        end
    end

    zip_file.close();

    datos(idx_zip).nombre_zip  = archivo_zip;
    datos(idx_zip).N           = N_valores(idx_zip);
    datos(idx_zip).imagenes    = nombres_imagenes;
    datos(idx_zip).originales  = tamanos_originales;
    datos(idx_zip).comprimidos = tamanos_comprimidos;

    fprintf('  -> %d imagenes TIF encontradas\n', length(nombres_imagenes));
end
fprintf('\n');

%% -----------------------------------------------------------------------
%% PASO 2: TABLA RAW — tamaños originales, comprimidos y CID sin restar
%% -----------------------------------------------------------------------

fprintf('=== TABLA 1: TAMANHOS ORIGINALES, COMPRIMIDOS Y CID RAW ===\n\n');

for idx_zip = 1:length(datos)
    fprintf('--- %s ---\n', datos(idx_zip).nombre_zip);
    fprintf('%-40s %18s %18s %12s\n', 'Imagen', 'Original (B)', 'Comprimido (B)', 'CID raw');
    fprintf('%s\n', repmat('-', 1, 92));

    for idx_img = 1:length(datos(idx_zip).imagenes)
        nombre     = datos(idx_zip).imagenes{idx_img};
        original   = datos(idx_zip).originales(idx_img);
        comprimido = datos(idx_zip).comprimidos(idx_img);
        CID_raw    = NaN;
        if original > 0
            CID_raw = comprimido / original;
        end
        fprintf('%-40s %18d %18d %12.6f\n', nombre, original, comprimido, CID_raw);
    end
    fprintf('\n');
end

%% -----------------------------------------------------------------------
%% PASO 3: CALCULAR CID NETO CON RESTA DE FONDO
%%
%%   CID = (comprimido_imagen - comprimido_fondo) / original_imagen
%% -----------------------------------------------------------------------

fprintf('=== TABLA 2: CID NETO = (comprimido - fondo_comp) / original ===\n\n');

datos_CID = struct('nombre_zip', {}, 'N', {}, 'imagenes', {}, ...
                   'comp_neto',  {}, 'original', {}, 'CID', {});

for idx_zip = 1:length(datos)

    idx_fondo = find(strcmpi(datos(idx_zip).imagenes, 'fondo.tif'), 1);
    if isempty(idx_fondo)
        error('No se encontro fondo.tif en %s', datos(idx_zip).nombre_zip);
    end

    fondo_comprimido = datos(idx_zip).comprimidos(idx_fondo);
    fondo_original   = datos(idx_zip).originales(idx_fondo);

    fprintf('--- %s ---\n', datos(idx_zip).nombre_zip);
    fprintf('    fondo.tif: original = %d B  |  comprimido = %d B\n', ...
            fondo_original, fondo_comprimido);
    fprintf('    Tamanho original constante para este N: %d B\n\n', fondo_original);
    fprintf('%-40s %22s %18s %12s\n', 'Imagen', 'comp - fondo_comp (B)', 'Original (B)', 'CID neto');
    fprintf('%s\n', repmat('-', 1, 96));

    nombres_arr   = {};
    comp_neto_arr = [];
    original_arr  = [];
    CID_arr       = [];

    for idx_img = 1:length(datos(idx_zip).imagenes)
        nombre = datos(idx_zip).imagenes{idx_img};

        if strcmpi(nombre, 'fondo.tif'), continue; end

        comp_neto = datos(idx_zip).comprimidos(idx_img) - fondo_comprimido;
        original  = datos(idx_zip).originales(idx_img);

        CID = NaN;
        if original > 0, CID = comp_neto / original; end

        fprintf('%-40s %22d %18d %12.6f\n', nombre, comp_neto, original, CID);

        nombres_arr{end+1}   = nombre;
        comp_neto_arr(end+1) = comp_neto;
        original_arr(end+1)  = original;
        CID_arr(end+1)       = CID;
    end
    fprintf('\n');

    datos_CID(idx_zip).nombre_zip = datos(idx_zip).nombre_zip;
    datos_CID(idx_zip).N          = datos(idx_zip).N;
    datos_CID(idx_zip).imagenes   = nombres_arr;
    datos_CID(idx_zip).comp_neto  = comp_neto_arr;
    datos_CID(idx_zip).original   = original_arr;
    datos_CID(idx_zip).CID        = CID_arr;
end

%% -----------------------------------------------------------------------
%% PASO 4: GUARDAR CSVs
%% -----------------------------------------------------------------------

fprintf('Construyendo CSVs...\n');

todos_nombres = {};
for idx_zip = 1:length(datos_CID)
    todos_nombres = union(todos_nombres, datos_CID(idx_zip).imagenes);
end
todos_nombres = sort(todos_nombres);

num_imagenes = length(todos_nombres);
num_zips     = length(datos_CID);

nombres_col = cellfun(@(z) strrep(strrep(z, 'imagenes_', ''), '.zip', ''), ...
                      archivos_zip, 'UniformOutput', false);

matriz_comp_neto  = NaN(num_imagenes, num_zips);
matriz_CID        = NaN(num_imagenes, num_zips);
matriz_originales = NaN(num_imagenes, num_zips);

for idx_img = 1:num_imagenes
    for idx_zip = 1:num_zips
        idx_e = find(strcmpi(datos_CID(idx_zip).imagenes, todos_nombres{idx_img}), 1);
        if ~isempty(idx_e)
            matriz_comp_neto(idx_img, idx_zip)  = datos_CID(idx_zip).comp_neto(idx_e);
            matriz_CID(idx_img, idx_zip)         = datos_CID(idx_zip).CID(idx_e);
            matriz_originales(idx_img, idx_zip)  = datos_CID(idx_zip).original(idx_e);
        end
    end
end

writetable(array2table(matriz_comp_neto,  'VariableNames', nombres_col, 'RowNames', todos_nombres), ...
           'tamanos_comprimidos_menos_fondo.csv', 'WriteRowNames', true);
writetable(array2table(matriz_CID,        'VariableNames', nombres_col, 'RowNames', todos_nombres), ...
           'CID.csv', 'WriteRowNames', true);
writetable(array2table(matriz_originales, 'VariableNames', nombres_col, 'RowNames', todos_nombres), ...
           'tamanos_originales.csv', 'WriteRowNames', true);

fprintf('  Guardados: tamanos_comprimidos_menos_fondo.csv, CID.csv, tamanos_originales.csv\n\n');

%% -----------------------------------------------------------------------
%% FUNCIÓN AUXILIAR: construir listas (M, CID) para un ZIP dado
%% -----------------------------------------------------------------------
function [M_lista, CID_lista] = obtener_M_CID(idx_zip, N_actual, M_estandar, datos_CID)
    M_lista   = [];
    CID_lista = [];

    for m = M_estandar
        if m > N_actual, continue; end

        % Saltar si existe la versión _MigualN (se añade al final)
        if ~isempty(find(strcmpi(datos_CID(idx_zip).imagenes, ...
                sprintf('intermedia_M%04d_MigualN.tif', m)), 1))
            continue;
        end

        idx_e = find(strcmpi(datos_CID(idx_zip).imagenes, ...
                     sprintf('intermedia_M%04d.tif', m)), 1);
        if ~isempty(idx_e) && ~isnan(datos_CID(idx_zip).CID(idx_e))
            M_lista(end+1)   = m;
            CID_lista(end+1) = datos_CID(idx_zip).CID(idx_e);
        end
    end

    % M = N: archivo _MigualN.tif
    idx_e = find(strcmpi(datos_CID(idx_zip).imagenes, ...
                 sprintf('intermedia_M%04d_MigualN.tif', N_actual)), 1);
    if ~isempty(idx_e) && ~isnan(datos_CID(idx_zip).CID(idx_e))
        M_lista(end+1)   = N_actual;
        CID_lista(end+1) = datos_CID(idx_zip).CID(idx_e);
    end

    [M_lista, orden] = sort(M_lista);
    CID_lista = CID_lista(orden);
end

%% -----------------------------------------------------------------------
%% FUNCIÓN AUXILIAR: aplicar etiquetas de M al eje X (subplots)
%% -----------------------------------------------------------------------
function aplicar_xticks_M(M_lista, N_actual)
    set(gca, 'XTick', M_lista);
    etiquetas = cell(1, length(M_lista));
    for k = 1:length(M_lista)
        if M_lista(k) == N_actual
            etiquetas{k} = sprintf('%d\n(=N)', M_lista(k));
        else
            etiquetas{k} = num2str(M_lista(k));
        end
    end
    set(gca, 'XTickLabel', etiquetas);
    set(gca, 'TickLabelInterpreter', 'none');
end

%% -----------------------------------------------------------------------
%% PASO 5: RECOPILAR CID DE red.tif, aleatoria.tif e intermedia_M0001.tif
%% -----------------------------------------------------------------------

fprintf('Recopilando CIDs de red, aleatoria e intermedia M=1...\n');

N_red   = [];  CID_red   = [];
N_rand  = [];  CID_rand  = [];
N_M1    = [];  CID_M1    = [];

for idx_zip = 1:num_zips
    N_actual = N_valores(idx_zip);

    idx_e = find(strcmpi(datos_CID(idx_zip).imagenes, 'red.tif'), 1);
    if ~isempty(idx_e) && ~isnan(datos_CID(idx_zip).CID(idx_e))
        N_red(end+1)   = N_actual;
        CID_red(end+1) = datos_CID(idx_zip).CID(idx_e);
    end

    idx_e = find(strcmpi(datos_CID(idx_zip).imagenes, 'aleatoria.tif'), 1);
    if ~isempty(idx_e) && ~isnan(datos_CID(idx_zip).CID(idx_e))
        N_rand(end+1)   = N_actual;
        CID_rand(end+1) = datos_CID(idx_zip).CID(idx_e);
    end

    idx_e = find(strcmpi(datos_CID(idx_zip).imagenes, 'intermedia_M0001.tif'), 1);
    if ~isempty(idx_e) && ~isnan(datos_CID(idx_zip).CID(idx_e))
        N_M1(end+1)   = N_actual;
        CID_M1(end+1) = datos_CID(idx_zip).CID(idx_e);
    end
end

%% -----------------------------------------------------------------------
%% PASO 6: GRÁFICA — CID vs M, subplots por N
%% -----------------------------------------------------------------------

fprintf('Generando graficas CID vs M...\n');
colores = lines(num_zips);
figure('Position', [100, 100, 1300, 850], 'Name', 'CID vs M por N');

for idx_zip = 1:num_zips
    N_actual = N_valores(idx_zip);
    [M_lista, CID_lista] = obtener_M_CID(idx_zip, N_actual, M_estandar, datos_CID);

    subplot(2, 2, idx_zip);

    tiene_MN = ~isempty(M_lista) && M_lista(end) == N_actual;

    if tiene_MN
        plot(M_lista(1:end-1), CID_lista(1:end-1), 'o-', 'LineWidth', 2.5, ...
             'MarkerSize', 9, 'Color', colores(idx_zip,:), ...
             'MarkerFaceColor', colores(idx_zip,:), ...
             'DisplayName', 'CID intermedias');
        hold on;
        plot([M_lista(end-1), N_actual], [CID_lista(end-1), CID_lista(end)], ...
             '-', 'LineWidth', 2.5, 'Color', colores(idx_zip,:), ...
             'HandleVisibility', 'off');
        plot(N_actual, CID_lista(end), 'o', 'MarkerSize', 9, ...
             'Color', colores(idx_zip,:), 'MarkerFaceColor', colores(idx_zip,:), ...
             'HandleVisibility', 'off');
    else
        plot(M_lista, CID_lista, 'o-', 'LineWidth', 2.5, 'MarkerSize', 9, ...
             'Color', colores(idx_zip,:), 'MarkerFaceColor', colores(idx_zip,:), ...
             'DisplayName', 'CID intermedias');
    end
    hold on;

    % Línea de referencia: CID aleatoria para este N
    idx_rand_N = find(N_rand == N_actual, 1);
    if ~isempty(idx_rand_N)
        yline(CID_rand(idx_rand_N), '--r', 'LineWidth', 1.5, ...
              'DisplayName', 'CID aleatoria');
    end

    % Línea de referencia: CID red para este N
    idx_red_N = find(N_red == N_actual, 1);
    if ~isempty(idx_red_N)
        yline(CID_red(idx_red_N), '--g', 'LineWidth', 1.5, ...
              'DisplayName', 'CID red');
    end

    title(sprintf('N = %d', N_actual), 'FontSize', 13, 'FontWeight', 'bold');
    xlabel('M (numero de subgrupos)', 'FontSize', 11);
    ylabel('CID = (comp - fondo_{comp}) / original', 'FontSize', 10);
    legend('Location', 'best', 'FontSize', 9);
    set(gca, 'XScale', 'log');
    if ~isempty(M_lista)
        xlim([M_lista(1) * 10^(-0.15), M_lista(end) * 10^(0.15)]);
        aplicar_xticks_M(M_lista, N_actual);
    end
    grid on;
    set(gca, 'FontSize', 10);
end

sgtitle('CID vs Numero de Subgrupos M', 'FontSize', 14, 'FontWeight', 'bold');
saveas(gcf, 'CID_vs_M_subgrupos.png');
fprintf('  Guardado: CID_vs_M_subgrupos.png\n');

%% -----------------------------------------------------------------------
%% PASO 6: GRÁFICA — CID vs M, todas las curvas superpuestas
%% -----------------------------------------------------------------------

figure('Position', [200, 200, 1000, 600], 'Name', 'CID vs M - Comparacion N');

for idx_zip = 1:num_zips
    N_actual = N_valores(idx_zip);
    [M_lista, CID_lista] = obtener_M_CID(idx_zip, N_actual, M_estandar, datos_CID);

    tiene_MN = ~isempty(M_lista) && M_lista(end) == N_actual;

    if tiene_MN
        plot(M_lista(1:end-1), CID_lista(1:end-1), 'o-', 'LineWidth', 2.5, ...
             'MarkerSize', 9, 'Color', colores(idx_zip,:), ...
             'MarkerFaceColor', colores(idx_zip,:), ...
             'DisplayName', sprintf('N = %d', N_actual));
        hold on;
        plot([M_lista(end-1), N_actual], [CID_lista(end-1), CID_lista(end)], ...
             '-', 'LineWidth', 2.5, 'Color', colores(idx_zip,:), ...
             'HandleVisibility', 'off');
        plot(N_actual, CID_lista(end), 'o', 'MarkerSize', 9, ...
             'Color', colores(idx_zip,:), 'MarkerFaceColor', colores(idx_zip,:), ...
             'HandleVisibility', 'off');
    else
        plot(M_lista, CID_lista, 'o-', 'LineWidth', 2.5, 'MarkerSize', 9, ...
             'Color', colores(idx_zip,:), 'MarkerFaceColor', colores(idx_zip,:), ...
             'DisplayName', sprintf('N = %d', N_actual));
        hold on;
    end
end

title('CID vs M  (todos los N)', 'FontSize', 14, 'FontWeight', 'bold');
xlabel('M (numero de subgrupos)', 'FontSize', 12);
ylabel('CID = (comp - fondo_{comp}) / original', 'FontSize', 12);
legend('Location', 'best', 'FontSize', 11);

M_ticks = [1, 5, 10, 20, 50, 100, 200, 500, 1000, 5000];
set(gca, 'XScale', 'log');
xlim([M_ticks(1) * 10^(-0.15), M_ticks(end) * 10^(0.15)]);
set(gca, 'XTick', M_ticks);
set(gca, 'XTickLabel', {'1','5','10','20','50','100','200','500','1000','5000'});

grid on;
set(gca, 'FontSize', 10);

saveas(gcf, 'CID_vs_M_comparacion.png');
fprintf('  Guardado: CID_vs_M_comparacion.png\n');

%% -----------------------------------------------------------------------
%% PASO 9: GRÁFICA — CID de red.tif vs N (individual)
%% -----------------------------------------------------------------------

fprintf('Generando grafica CID red vs N...\n');
figure('Position', [100, 100, 800, 500], 'Name', 'CID red vs N');
plot(N_red, CID_red, 's-', 'LineWidth', 2.5, 'MarkerSize', 10, ...
     'Color', [0.2 0.5 0.9], 'MarkerFaceColor', [0.2 0.5 0.9]);
title('CID de la imagen red vs N', 'FontSize', 14, 'FontWeight', 'bold');
xlabel('N (numero de particulas)', 'FontSize', 12);
ylabel('CID = (comp - fondo_{comp}) / original', 'FontSize', 12);
set(gca, 'XScale', 'log');
xlim([N_red(1) * 10^(-0.15), N_red(end) * 10^(0.15)]);
set(gca, 'XTick', N_red);
set(gca, 'XTickLabel', arrayfun(@num2str, N_red, 'UniformOutput', false));
grid on;  set(gca, 'FontSize', 11);
saveas(gcf, 'CID_red_vs_N.png');
fprintf('  Guardado: CID_red_vs_N.png\n');

%% -----------------------------------------------------------------------
%% PASO 10: GRÁFICA — CID de aleatoria.tif vs N (individual)
%% -----------------------------------------------------------------------

fprintf('Generando grafica CID aleatoria vs N...\n');
figure('Position', [200, 100, 800, 500], 'Name', 'CID aleatoria vs N');
plot(N_rand, CID_rand, 'o-', 'LineWidth', 2.5, 'MarkerSize', 10, ...
     'Color', [0.9 0.4 0.1], 'MarkerFaceColor', [0.9 0.4 0.1]);
title('CID de la imagen aleatoria vs N', 'FontSize', 14, 'FontWeight', 'bold');
xlabel('N (numero de particulas)', 'FontSize', 12);
ylabel('CID = (comp - fondo_{comp}) / original', 'FontSize', 12);
set(gca, 'XScale', 'log');
xlim([N_rand(1) * 10^(-0.15), N_rand(end) * 10^(0.15)]);
set(gca, 'XTick', N_rand);
set(gca, 'XTickLabel', arrayfun(@num2str, N_rand, 'UniformOutput', false));
grid on;  set(gca, 'FontSize', 11);
saveas(gcf, 'CID_aleatoria_vs_N.png');
fprintf('  Guardado: CID_aleatoria_vs_N.png\n');

%% -----------------------------------------------------------------------
%% PASO 11: GRÁFICA — Comparación CID red.tif vs intermedia_M0001.tif
%% -----------------------------------------------------------------------

fprintf('Generando grafica comparacion red vs M1...\n');
figure('Position', [300, 100, 800, 500], 'Name', 'CID red vs M1');

% Usar los N comunes a ambas series
[N_comun_redM1, ia, ib] = intersect(N_red, N_M1);

plot(N_comun_redM1, CID_red(ia), 's-', 'LineWidth', 2.5, 'MarkerSize', 10, ...
     'Color', [0.2 0.5 0.9], 'MarkerFaceColor', [0.2 0.5 0.9], ...
     'DisplayName', 'red');
hold on;
plot(N_comun_redM1, CID_M1(ib), '^-', 'LineWidth', 2.5, 'MarkerSize', 10, ...
     'Color', [0.5 0.2 0.8], 'MarkerFaceColor', [0.5 0.2 0.8], ...
     'DisplayName', 'intermedia\_M0001');

title('Comparacion CID: red vs intermedia M=1', 'FontSize', 14, 'FontWeight', 'bold');
xlabel('N (numero de particulas)', 'FontSize', 12);
ylabel('CID = (comp - fondo_{comp}) / original', 'FontSize', 12);
legend('Location', 'best', 'FontSize', 11);
set(gca, 'XScale', 'log');
xlim([N_comun_redM1(1) * 10^(-0.15), N_comun_redM1(end) * 10^(0.15)]);
set(gca, 'XTick', N_comun_redM1);
set(gca, 'XTickLabel', arrayfun(@num2str, N_comun_redM1, 'UniformOutput', false));
grid on;  set(gca, 'FontSize', 11);
saveas(gcf, 'CID_red_vs_M1.png');
fprintf('  Guardado: CID_red_vs_M1.png\n');

%% -----------------------------------------------------------------------
%% PASO 12: GRÁFICA — Comparación CID red.tif vs aleatoria.tif
%% -----------------------------------------------------------------------

fprintf('Generando grafica comparacion red vs aleatoria...\n');
figure('Position', [400, 100, 800, 500], 'Name', 'CID red vs aleatoria');

[N_comun_ra, ia, ib] = intersect(N_red, N_rand);

plot(N_comun_ra, CID_red(ia), 's-', 'LineWidth', 2.5, 'MarkerSize', 10, ...
     'Color', [0.2 0.5 0.9], 'MarkerFaceColor', [0.2 0.5 0.9], ...
     'DisplayName', 'red');
hold on;
plot(N_comun_ra, CID_rand(ib), 'o-', 'LineWidth', 2.5, 'MarkerSize', 10, ...
     'Color', [0.9 0.4 0.1], 'MarkerFaceColor', [0.9 0.4 0.1], ...
     'DisplayName', 'aleatoria');

title('Comparacion CID: red vs aleatoria', 'FontSize', 14, 'FontWeight', 'bold');
xlabel('N (numero de particulas)', 'FontSize', 12);
ylabel('CID = (comp - fondo_{comp}) / original', 'FontSize', 12);
legend('Location', 'best', 'FontSize', 11);
set(gca, 'XScale', 'log');
xlim([N_comun_ra(1) * 10^(-0.15), N_comun_ra(end) * 10^(0.15)]);
set(gca, 'XTick', N_comun_ra);
set(gca, 'XTickLabel', arrayfun(@num2str, N_comun_ra, 'UniformOutput', false));
grid on;  set(gca, 'FontSize', 11);
saveas(gcf, 'CID_red_vs_aleatoria.png');
fprintf('  Guardado: CID_red_vs_aleatoria.png\n');

%% -----------------------------------------------------------------------
%% PASO 13: GRÁFICA — Ratio CID_intermedia(M) / CID_aleatoria por N
%%
%% Para cada grupo N, se divide el CID de cada intermedia_M*.tif entre
%% el CID de aleatoria.tif del mismo grupo.
%% -----------------------------------------------------------------------

fprintf('Generando grafica ratio CID_intermedia / CID_aleatoria...\n');

figure('Position', [500, 100, 1000, 600], 'Name', 'Ratio CID intermedia / aleatoria');
colores_ratio = lines(num_zips);

for idx_zip = 1:num_zips
    N_actual = N_valores(idx_zip);

    % CID de aleatoria para este N
    idx_rand = find(strcmpi(datos_CID(idx_zip).imagenes, 'aleatoria.tif'), 1);
    if isempty(idx_rand) || isnan(datos_CID(idx_zip).CID(idx_rand))
        continue;
    end
    CID_aleat_N = datos_CID(idx_zip).CID(idx_rand);

    % Obtener M_lista y CID_lista de las intermedias
    [M_lista, CID_lista] = obtener_M_CID(idx_zip, N_actual, M_estandar, datos_CID);

    if isempty(M_lista), continue; end

    ratio = CID_lista / CID_aleat_N;

    tiene_MN = M_lista(end) == N_actual;

    if tiene_MN
        plot(M_lista(1:end-1), ratio(1:end-1), 'o-', 'LineWidth', 2.5, ...
             'MarkerSize', 9, 'Color', colores_ratio(idx_zip,:), ...
             'MarkerFaceColor', colores_ratio(idx_zip,:), ...
             'DisplayName', sprintf('N = %d', N_actual));
        hold on;
        plot([M_lista(end-1), N_actual], [ratio(end-1), ratio(end)], ...
             '-', 'LineWidth', 2.5, 'Color', colores_ratio(idx_zip,:), ...
             'HandleVisibility', 'off');
        plot(N_actual, ratio(end), 'o', 'MarkerSize', 9, ...
             'Color', colores_ratio(idx_zip,:), ...
             'MarkerFaceColor', colores_ratio(idx_zip,:), ...
             'HandleVisibility', 'off');
    else
        plot(M_lista, ratio, 'o-', 'LineWidth', 2.5, 'MarkerSize', 9, ...
             'Color', colores_ratio(idx_zip,:), ...
             'MarkerFaceColor', colores_ratio(idx_zip,:), ...
             'DisplayName', sprintf('N = %d', N_actual));
        hold on;
    end
end

% Línea de referencia en ratio = 1 (igual que aleatoria)
yline(1, '--k', 'LineWidth', 1.5, 'DisplayName', 'CID_{aleatoria}');

title('Ratio CID_{intermedia}(M) / CID_{aleatoria}  vs M', ...
      'FontSize', 14, 'FontWeight', 'bold');
xlabel('M (numero de subgrupos)', 'FontSize', 12);
ylabel('CID / CID_{aleatoria}', 'FontSize', 12);
legend('Location', 'best', 'FontSize', 11);

M_ticks = [1, 5, 10, 20, 50, 100, 200, 500, 1000, 5000];
set(gca, 'XScale', 'log');
xlim([M_ticks(1) * 10^(-0.15), M_ticks(end) * 10^(0.15)]);
set(gca, 'XTick', M_ticks);
set(gca, 'XTickLabel', {'1','5','10','20','50','100','200','500','1000','5000'});
grid on;  set(gca, 'FontSize', 11);

saveas(gcf, 'CID_ratio_intermedia_aleatoria.png');
fprintf('  Guardado: CID_ratio_intermedia_aleatoria.png\n');

%% -----------------------------------------------------------------------
%% PASO 14: GUARDAR EN .mat
%% -----------------------------------------------------------------------
save('resultados_analisis.mat', 'datos', 'datos_CID', ...
     'matriz_comp_neto', 'matriz_CID', 'matriz_originales', ...
     'todos_nombres', 'N_valores', ...
     'N_red', 'CID_red', 'N_rand', 'CID_rand', 'N_M1', 'CID_M1');
fprintf('  Guardado: resultados_analisis.mat\n');

fprintf('\nAnalisis completado!\n');