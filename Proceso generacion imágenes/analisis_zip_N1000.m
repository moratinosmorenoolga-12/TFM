clear all; close all; clc;

%% ANÁLISIS DE COMPRESIÓN Y CID DE LAS IMÁGENES GENERADAS
% Este script lee directamente el archivo .zip ya existente en el directorio
% y calcula el CID (Computable Information Density) para cada imagen.
%
% Proceso:
%   1. Leer tamaño original de los .tif (constante para todas las imágenes)
%   2. Leer tamaño comprimido de cada archivo dentro del .zip existente
%   3. Restar el tamaño comprimido del fondo
%   4. Calcular CID = (tamaño comprimido - fondo comprimido) / tamaño original
%   5. Graficar resultados
%   6. Análisis de variabilidad: estadísticos + gráficas

N            = 1000;
M            = 10;
num_imagenes = 50;

% Ruta al archivo .zip ya existente en el directorio
ruta_zip = 'imagenes_subgrupos_N1000_M10.zip';

fprintf('================================================\n');
fprintf('Analisis de compresion y CID\n');
fprintf('Leyendo zip: %s\n', ruta_zip);
fprintf('================================================\n\n');

%% LEER CONTENIDO DEL ZIP (tamaños comprimidos y sin comprimir)
info_zip = zip_info(ruta_zip);

fprintf('Archivos encontrados en el zip:\n');
for k = 1:length(info_zip)
    fprintf('  %s  (comprimido: %d bytes, original: %d bytes)\n', ...
            info_zip(k).nombre, info_zip(k).tam_comprimido, info_zip(k).tam_sin_comprimir);
end
fprintf('\n');

%% PASO 1: TAMAÑO ORIGINAL (CONSTANTE)
nombre_fondo = 'imagenes_subgrupos_N1000_M10/fondo.tif';
tam_original = get_uncompressed_size(info_zip, nombre_fondo);
fprintf('Tamaño original (sin comprimir): %d bytes\n\n', tam_original);

%% PASO 2: LEER TAMAÑOS COMPRIMIDOS DESDE EL ZIP

% --- Fondo ---
tam_zip_fondo = get_compressed_size(info_zip, nombre_fondo);
fprintf('fondo.tif         -> comprimido: %8d bytes\n', tam_zip_fondo);

% --- Imagen aleatoria ---
nombre_aleatoria = 'imagenes_subgrupos_N1000_M10/aleatoria.tif';
tam_zip_aleatoria = get_compressed_size(info_zip, nombre_aleatoria);
fprintf('aleatoria.tif     -> comprimido: %8d bytes\n', tam_zip_aleatoria);

% --- Las imágenes con subgrupos ---
tam_zip_imagenes = zeros(num_imagenes, 1);
for img_idx = 1:num_imagenes
    nombre = sprintf('imagenes_subgrupos_N1000_M10/imagen_%02d_N%d_M%d.tif', ...
                     img_idx, N, M);
    tam_zip_imagenes(img_idx) = get_compressed_size(info_zip, nombre);
    fprintf('imagen_%02d         -> comprimido: %8d bytes\n', ...
            img_idx, tam_zip_imagenes(img_idx));
end

%% PASO 3: RESTAR EL FONDO COMPRIMIDO
fprintf('\n--- Tamaño comprimido neto (imagen - fondo) ---\n');

tam_neto_aleatoria = tam_zip_aleatoria - tam_zip_fondo;
fprintf('aleatoria.tif  neto: %d bytes\n', tam_neto_aleatoria);

tam_neto_imagenes = tam_zip_imagenes - tam_zip_fondo;
for img_idx = 1:num_imagenes
    fprintf('imagen_%02d      neto: %d bytes\n', img_idx, tam_neto_imagenes(img_idx));
end

%% PASO 4: CÁLCULO DEL CID
% CID = (tamaño comprimido - fondo comprimido) / tamaño original
fprintf('\n--- CID ---\n');

CID_aleatoria = tam_neto_aleatoria / tam_original;
fprintf('CID aleatoria: %.6f\n', CID_aleatoria);

CID_imagenes = tam_neto_imagenes / tam_original;
for img_idx = 1:num_imagenes
    fprintf('CID imagen_%02d: %.6f\n', img_idx, CID_imagenes(img_idx));
end

%% PASO 5: TABLA RESUMEN
fprintf('\n--- TABLA RESUMEN ---\n');
fprintf('%-15s %15s %15s %12s\n', 'Imagen', 'Zip (bytes)', 'Neto (bytes)', 'CID');
fprintf('%s\n', repmat('-', 1, 57));
fprintf('%-15s %15d %15d %12.6f\n', ...
        'aleatoria', tam_zip_aleatoria, tam_neto_aleatoria, CID_aleatoria);
for img_idx = 1:num_imagenes
    fprintf('%-15s %15d %15d %12.6f\n', ...
            sprintf('imagen_%02d', img_idx), ...
            tam_zip_imagenes(img_idx), ...
            tam_neto_imagenes(img_idx), ...
            CID_imagenes(img_idx));
end

%% PASO 6: GRÁFICA DEL CID
tick_pos    = 1:10:num_imagenes;          % posiciones: 1, 11, 21, 31, 41
tick_labels = arrayfun(@num2str, tick_pos, 'UniformOutput', false);

figure('Name', 'CID por imagen', 'Position', [100, 100, 900, 500]);
bar(1:num_imagenes, CID_imagenes, 'FaceColor', [0.2, 0.5, 0.8], 'EdgeColor', 'k');
set(gca, 'XTick', tick_pos, 'XTickLabel', tick_labels, 'FontSize', 11);
xlabel('Imagen', 'FontSize', 13);
ylabel('CID', 'FontSize', 13);
title(sprintf('CID por imagen  (N=%d, M=%d subgrupos)', N, M), 'FontSize', 14);
grid on; box on;
saveas(gcf, 'grafica_CID.png');
fprintf('\nGrafica CID guardada: grafica_CID.png\n');

%% -----------------------------------------------------------------------
%% ANÁLISIS DE VARIABILIDAD
%% -----------------------------------------------------------------------

fprintf('\n================================================\n');
fprintf('ANALISIS DE VARIABILIDAD DE LOS CID\n');
fprintf('================================================\n\n');

%% ESTADÍSTICOS DESCRIPTIVOS
media       = mean(CID_imagenes);
desv_std    = std(CID_imagenes);
coef_var    = (desv_std / media) * 100;
val_min     = min(CID_imagenes);
val_max     = max(CID_imagenes);
rango       = val_max - val_min;
mediana_val = median(CID_imagenes);
q1          = quantile(CID_imagenes, 0.25);
q3          = quantile(CID_imagenes, 0.75);
iqr_val     = q3 - q1;
err_std     = desv_std / sqrt(num_imagenes);
ic95_inf    = media - 1.96 * err_std;
ic95_sup    = media + 1.96 * err_std;

fprintf('--- Estadisticos del CID (%d imagenes con subgrupos) ---\n', num_imagenes);
fprintf('  Media:                    %.6f\n', media);
fprintf('  Desviacion estandar:      %.6f\n', desv_std);
fprintf('  Coeficiente de variacion: %.2f %%\n', coef_var);
fprintf('  Minimo:                   %.6f\n', val_min);
fprintf('  Maximo:                   %.6f\n', val_max);
fprintf('  Rango (max - min):        %.6f\n', rango);
fprintf('  Mediana:                  %.6f\n', mediana_val);
fprintf('  Q1 (25%%):                 %.6f\n', q1);
fprintf('  Q3 (75%%):                 %.6f\n', q3);
fprintf('  IQR (Q3 - Q1):            %.6f\n', iqr_val);
fprintf('  Error estandar:           %.6f\n', err_std);
fprintf('  IC 95%% [%.6f,  %.6f]\n\n', ic95_inf, ic95_sup);

% Interpretación automática del CV
fprintf('--- Interpretacion del coeficiente de variacion ---\n');
if coef_var < 5
    fprintf('  CV = %.2f%% -> Variabilidad MUY BAJA:\n', coef_var);
    fprintf('  El CID es robusto a la posicion aleatoria de los subgrupos.\n');
elseif coef_var < 15
    fprintf('  CV = %.2f%% -> Variabilidad MODERADA:\n', coef_var);
    fprintf('  La posicion aleatoria de los subgrupos tiene cierta influencia.\n');
else
    fprintf('  CV = %.2f%% -> Variabilidad ALTA:\n', coef_var);
    fprintf('  La posicion aleatoria influye significativamente en el CID.\n');
end
fprintf('\n');

%% FIGURA 2: PUNTOS INDIVIDUALES + MEDIA + BANDAS std e IC 95%
figure('Name', 'CID - Dispersion', 'Position', [200, 200, 950, 520]);
hold on;

% Banda ± std (azul claro)
fill([0.5, num_imagenes+0.5, num_imagenes+0.5, 0.5], ...
     [media-desv_std, media-desv_std, media+desv_std, media+desv_std], ...
     [0.8, 0.9, 1.0], 'FaceAlpha', 0.5, 'EdgeColor', 'none');

% Banda IC 95% (rojo claro)
fill([0.5, num_imagenes+0.5, num_imagenes+0.5, 0.5], ...
     [ic95_inf, ic95_inf, ic95_sup, ic95_sup], ...
     [1.0, 0.8, 0.8], 'FaceAlpha', 0.5, 'EdgeColor', 'none');

% Puntos individuales
scatter(1:num_imagenes, CID_imagenes, 80, [0.2, 0.5, 0.8], 'filled', ...
        'MarkerEdgeColor', 'k', 'LineWidth', 0.8);

% Línea de la media
yline(media, '-k', 'LineWidth', 2, ...
      'Label', sprintf('Media = %.5f', media), 'FontSize', 10);

hold off;

margen_y = max(0.3 * rango, 3 * desv_std);
ylim([val_min - margen_y, val_max + margen_y]);

set(gca, 'XTick', tick_pos, 'XTickLabel', tick_labels, 'FontSize', 11);
xlabel('Imagen', 'FontSize', 13);
ylabel('CID', 'FontSize', 13);
title(sprintf('CID por imagen: puntos individuales, media, ±std e IC 95%%  (N=%d, M=%d)', ...
              N, M), 'FontSize', 12);
legend({'Banda ±std', 'Banda IC 95%', 'Puntos individuales', 'Media'}, ...
       'Location', 'best', 'FontSize', 10);
grid on; box on;
saveas(gcf, 'grafica_CID_dispersion.png');
fprintf('Grafica dispersion guardada: grafica_CID_dispersion.png\n');

%% FIGURA 3: BOXPLOT del CID con puntos superpuestos
figure('Name', 'Boxplot CID', 'Position', [250, 250, 600, 500]);
boxplot(CID_imagenes, 'Labels', {'Imagenes subgrupos'}, 'Widths', 0.4);
hold on;
jitter = 0.12 * (rand(num_imagenes, 1) - 0.5);
scatter(ones(num_imagenes,1) + jitter, CID_imagenes, 55, ...
        [0.2, 0.5, 0.8], 'filled', 'MarkerEdgeColor', 'k', 'LineWidth', 0.7);
yline(CID_aleatoria, '--r', 'LineWidth', 1.8, ...
      'Label', sprintf('CID aleatoria = %.5f', CID_aleatoria), 'FontSize', 10);
hold off;
ylabel('CID', 'FontSize', 13);
title(sprintf('Boxplot del CID  (N=%d, M=%d subgrupos)', N, M), 'FontSize', 13);
grid on; box on;
saveas(gcf, 'grafica_CID_boxplot.png');
fprintf('Grafica boxplot CID guardada: grafica_CID_boxplot.png\n');

%% -----------------------------------------------------------------------
%% FUNCIONES AUXILIARES
%% -----------------------------------------------------------------------

function info = zip_info(ruta_zip)
    import java.util.zip.ZipFile;
    import java.io.File;

    zf      = ZipFile(File(ruta_zip));
    entries = zf.entries();
    info    = struct('nombre', {}, 'tam_comprimido', {}, 'tam_sin_comprimir', {});
    k       = 0;

    while entries.hasMoreElements()
        entry = entries.nextElement();
        k = k + 1;
        info(k).nombre            = char(entry.getName());
        info(k).tam_comprimido    = entry.getCompressedSize();
        info(k).tam_sin_comprimir = entry.getSize();
    end
    zf.close();
end

function tam = get_compressed_size(info_zip, nombre_archivo)
    for k = 1:length(info_zip)
        if strcmp(info_zip(k).nombre, nombre_archivo)
            tam = info_zip(k).tam_comprimido;
            return;
        end
    end
    error('Archivo no encontrado en el zip: %s\nNombres disponibles:\n%s', ...
          nombre_archivo, strjoin({info_zip.nombre}, '\n'));
end

function tam = get_uncompressed_size(info_zip, nombre_archivo)
    for k = 1:length(info_zip)
        if strcmp(info_zip(k).nombre, nombre_archivo)
            tam = info_zip(k).tam_sin_comprimir;
            return;
        end
    end
    error('Archivo no encontrado en el zip: %s\nNombres disponibles:\n%s', ...
          nombre_archivo, strjoin({info_zip.nombre}, '\n'));
end
