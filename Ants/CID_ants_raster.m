%% =========================================================
%  CID DE IMAGENES DE HORMIGAS — PIPELINE CON MASCARA
%
%  Estrategia:
%  1. Detectar el circulo de la placa
%  2. Enmascarar el exterior con valor 128 (constante)
%     → el exterior siempre aporta lo mismo al compresor
%     → al restar el fondo comprimido se cancela exactamente
%  3. Usar raster scan (fila por fila) 
%     → sin restriccion de potencia de 2
%     → se usa TODA la imagen 816x808 sin recortar
%  4. Comprimir con zlib (LZ77 + Huffman) y calcular CID
%  5. CID neto = (comprimido_imagen - comprimido_fondo) / L
% =========================================================
clear all; close all; clc;
clear functions;

%% --- PARAMETROS CONFIGURABLES ----------------------------
carpeta_imagenes = 'D:/Dense Ants in 4.5 cm cell/20.10.30 .45g';
N_frames_total   = 40500;
archivo_csv      = 'D:/Dense Ants in 4.5 cm cell/20.10.30 .45g/resultados_CID.csv';
mostrar_debug    = true;
guardar_cada_N   = 500;

% Carpeta donde se guardan las figuras (en directorio de MATLAB)
carpeta_plots = fullfile(pwd, 'plots_hormigas');

% Imagen de fondo real: placa vacia limpia y uniforme
ruta_fondo_real = 'D:/Dense Ants in 4.5 cm cell/20.10.30 .45g/plots/bg2.jpg';

% Valor constante para el exterior de la mascara (0-255)
% 128 = gris medio, minimiza el contraste en el borde del circulo
VALOR_MASCARA = 128;

% CIRCULO MANUAL — ajusta si la deteccion automatica falla (0 = automatico)
cx_manual = 378;
cy_manual = 380;
r_manual  = 378;

%% --- VERIFICAR RUTA Y DETECTAR FORMATO -------------------
fprintf('=== DIAGNOSTICO DE RUTA ===\n');
if ~isfolder(carpeta_imagenes)
    error('Carpeta no encontrada: %s', carpeta_imagenes);
end

ficheros_jpg = dir(fullfile(carpeta_imagenes, '*.jpg'));
if isempty(ficheros_jpg)
    ficheros_jpg = dir(fullfile(carpeta_imagenes, '*.JPG'));
end
if isempty(ficheros_jpg)
    error('No se encontraron archivos .jpg en la carpeta.');
end

fprintf('Primeros archivos encontrados:\n');
for k = 1:min(5, length(ficheros_jpg))
    fprintf('  [%d] %s\n', k, ficheros_jpg(k).name);
end
fprintf('Total: %d archivos jpg\n', length(ficheros_jpg));

nombre_ejemplo  = ficheros_jpg(1).name;
[~, sin_ext, ~] = fileparts(nombre_ejemplo);
tok = regexp(sin_ext, '^(.*?)(\d+)$', 'tokens');
if isempty(tok), error('No se detecta formato numerico en: %s', nombre_ejemplo); end
prefijo   = tok{1}{1};
n_digitos = length(tok{1}{2});
extension = '.jpg';
fmt_num   = sprintf('%%0%dd', n_digitos);
fprintf('Formato: "%s" + %d digitos  (ej: %s)\n', prefijo, n_digitos, nombre_ejemplo);

%% --- CONSTRUIR LISTA DE NOMBRES --------------------------
fprintf('\nConstruyendo lista de %d frames...\n', N_frames_total);
nombres_frames = cell(N_frames_total, 1);
for i = 1:N_frames_total
    nombres_frames{i} = [prefijo, sprintf(fmt_num, i), extension];
end

ruta_primer = fullfile(carpeta_imagenes, nombres_frames{1});
if ~isfile(ruta_primer)
    error('Frame 1 no encontrado: %s', ruta_primer);
end
fprintf('  OK Primer frame: %s\n', nombres_frames{1});
fprintf('  OK Ultimo frame: %s\n', nombres_frames{end});
fprintf('=== FIN DIAGNOSTICO ===\n\n');

%% --- LEER PRIMER FRAME -----------------------------------
img0 = leer_gris(ruta_primer);
[H_orig, W_orig] = size(img0);
fprintf('Tamano imagen: %d x %d px\n', H_orig, W_orig);

% L = numero total de pixeles (denominador del CID)
% Ahora es TODA la imagen, no un recorte
L = H_orig * W_orig;
fprintf('L (denominador CID) = %d pixeles (%dx%d)\n', L, H_orig, W_orig);

%% --- 1. DETECTAR CIRCULO ---------------------------------
if cx_manual > 0 && cy_manual > 0 && r_manual > 0
    cx = cx_manual;  cy = cy_manual;  r = r_manual;
    fprintf('Circulo MANUAL: centro=(%.0f, %.0f), radio=%.0f px\n', cx, cy, r);
else
    fprintf('Detectando circulo automaticamente...\n');
    img0_u8   = uint8(img0);
    radio_min = round(min(H_orig, W_orig) * 0.35);
    radio_max = round(min(H_orig, W_orig) * 0.48);
    [centros, radios, ~] = imfindcircles(img0_u8, [radio_min, radio_max], ...
        'ObjectPolarity', 'bright', 'Sensitivity', 0.92, ...
        'EdgeThreshold', 0.05, 'Method', 'TwoStage');
    if ~isempty(centros)
        cx = centros(1,1);  cy = centros(1,2);  r = round(radios(1) * 0.97);
        fprintf('  OK: centro=(%.0f, %.0f), radio=%.0f px\n', cx, cy, r);
    else
        fprintf('  Fallo. Usando umbral fijo...\n');
        binaria  = img0 > 60;
        [YY_g, XX_g] = ndgrid(1:H_orig, 1:W_orig);
        total_px = sum(binaria(:));
        cx = sum(sum(XX_g .* binaria)) / total_px;
        cy = sum(sum(YY_g .* binaria)) / total_px;
        r  = round(sqrt(total_px / pi) * 0.97);
        fprintf('  Fallback: centro=(%.0f, %.0f), radio=%.0f px\n', cx, cy, r);
    end
end

%% --- 2. CREAR MASCARA CIRCULAR ---------------------------
% mascara = true dentro del circulo, false fuera
[XX, YY] = meshgrid(1:W_orig, 1:H_orig);
mascara  = ((XX - cx).^2 + (YY - cy).^2) <= r^2;
n_px_interior = sum(mascara(:));
fprintf('Pixeles dentro del circulo: %d (%.1f%% del total)\n', ...
    n_px_interior, 100*n_px_interior/L);

%% --- 3. CARGAR FONDO REAL (bg1.jpg) ----------------------
fprintf('\nCargando fondo real: %s\n', ruta_fondo_real);
if ~isfile(ruta_fondo_real)
    error('No se encuentra el fondo: %s', ruta_fondo_real);
end

bg_raw = leer_gris(ruta_fondo_real);

% Redimensionar si es necesario
if size(bg_raw,1) ~= H_orig || size(bg_raw,2) ~= W_orig
    fprintf('  Redimensionando fondo de [%dx%d] a [%dx%d]...\n', ...
        size(bg_raw,1), size(bg_raw,2), H_orig, W_orig);
    bg_raw = imresize(bg_raw, [H_orig, W_orig]);
end

% Aplicar mascara al fondo: exterior = VALOR_MASCARA
bg_enmascarado = bg_raw;
bg_enmascarado(~mascara) = VALOR_MASCARA;
bg_uint8 = uint8(round(bg_enmascarado));

% Comprimir fondo con raster scan (fila por fila)
% El raster scan convierte la imagen 2D a 1D simplemente leyendo fila por fila
bg_seq      = bg_uint8(:);   % (:) aplica raster scan automaticamente
L_fondo_zip = length(zlib_compress(bg_seq));
fprintf('  Tamano comprimido del fondo: %d bytes\n', L_fondo_zip);
fprintf('  CID del fondo = %.6f\n', L_fondo_zip / L);

%% --- DEBUG: mostrar preprocesado -------------------------
if mostrar_debug
    % Imagen de hormigas enmascarada (para visualizar)
    img0_masked = img0;
    img0_masked(~mascara) = VALOR_MASCARA;

    fig_debug = figure('Name', 'Debug: pipeline con mascara', ...
        'Position', [50 50 1400 450]);

    subplot(1,4,1);
    imshow(uint8(img0));
    title('Original');

    subplot(1,4,2);
    imshow(uint8(img0_masked));
    title(sprintf('Enmascarada (ext=%d)', VALOR_MASCARA));

    subplot(1,4,3);
    imshow(bg_uint8);
    title('Fondo real (bg1) enmascarado');

    subplot(1,4,4);
    diff_img = double(img0_masked) - double(bg_enmascarado);
    diff_norm = uint8((diff_img - min(diff_img(:))) / ...
        (max(diff_img(:)) - min(diff_img(:))) * 255);
    imshow(diff_norm);
    title('Diferencia imagen - fondo');

    drawnow;

    if ~isfolder(carpeta_plots), mkdir(carpeta_plots); end
    exportgraphics(fig_debug, fullfile(carpeta_plots, 'debug_mascara.png'), ...
        'Resolution', 150);
    fprintf('Figura debug guardada en: %s\n', carpeta_plots);
end

%% --- INICIALIZAR ARRAYS ----------------------------------
CID_bruto = zeros(N_frames_total, 1);
CID_neto  = zeros(N_frames_total, 1);

%% --- REANUDAR DESDE DONDE SE DEJO -----------------------
frame_inicio = 1;
if isfile(archivo_csv)
    fprintf('\nCSV existente detectado. Cargando progreso...\n');
    T_prev = readtable(archivo_csv);
    n_prev = height(T_prev);
    if n_prev > 0 && n_prev < N_frames_total
        CID_bruto(1:n_prev) = T_prev.CID_bruto;
        CID_neto(1:n_prev)  = T_prev.CID_neto;
        frame_inicio = n_prev + 1;
        fprintf('  Reanudando desde frame %d\n', frame_inicio);
    elseif n_prev >= N_frames_total
        fprintf('  Todos los frames ya procesados.\n');
        frame_inicio = N_frames_total + 1;
    end
end

%% --- ABRIR POOL DE WORKERS -------------------------------
n_fisicos   = feature('numcores');
cluster     = parcluster('local');
max_workers = cluster.NumWorkers;
n_nucleos   = min(n_fisicos, max_workers);
fprintf('\nNucleos: %d fisicos, %d workers (limite licencia)\n', n_fisicos, max_workers);
if isempty(gcp('nocreate'))
    parpool('local', n_nucleos);
    fprintf('Pool de %d workers abierto.\n\n', n_nucleos);
else
    fprintf('Pool ya abierto (%d workers).\n\n', gcp('nocreate').NumWorkers);
end

%% --- BUCLE PRINCIPAL: CID POR FRAME (paralelo) -----------
fprintf('Procesando frames %d a %d en paralelo...\n', frame_inicio, N_frames_total);

% Variables locales para los workers
carpeta_loc   = carpeta_imagenes;
nombres_loc   = nombres_frames;
mascara_loc   = mascara;
bg_loc        = bg_enmascarado;
L_fondo_loc   = L_fondo_zip;
L_loc         = L;
VMASK         = VALOR_MASCARA;

n_pendientes  = N_frames_total - frame_inicio + 1;
CID_bruto_par = zeros(n_pendientes, 1);
CID_neto_par  = zeros(n_pendientes, 1);

t_inicio = tic;

parfor k = 1:n_pendientes

    i    = frame_inicio + k - 1;
    ruta = fullfile(carpeta_loc, nombres_loc{i});

    if ~isfile(ruta)
        CID_bruto_par(k) = NaN;
        CID_neto_par(k)  = NaN;
        continue;
    end

    % Leer imagen
    img_i = leer_gris(ruta);

    % Aplicar mascara: exterior = VALOR_MASCARA
    img_i(~mascara_loc) = VMASK;
    img_uint8 = uint8(round(img_i));

    % Raster scan: (:) lee la matriz fila por fila → secuencia 1D
    secuencia = img_uint8(:);

    % Comprimir y calcular CID
    L_zip            = length(zlib_compress(secuencia));
    CID_bruto_par(k) = L_zip / L_loc;
    CID_neto_par(k)  = (L_zip - L_fondo_loc) / L_loc;

end

% Volcar resultados
CID_bruto(frame_inicio:end) = CID_bruto_par;
CID_neto(frame_inicio:end)  = CID_neto_par;

% Guardar CSV
T = table(nombres_frames, CID_bruto, CID_neto, ...
    'VariableNames', {'frame', 'CID_bruto', 'CID_neto'});
writetable(T, archivo_csv);
fprintf('  -> CSV guardado: %s\n', archivo_csv);
fprintf('Procesamiento completado en %.1f min\n', toc(t_inicio)/60);

%% --- GRAFICAS Y GUARDADO ---------------------------------
frames_idx = 1:N_frames_total;
validos    = ~isnan(CID_neto);

if ~isfolder(carpeta_plots), mkdir(carpeta_plots); end
fprintf('\nGuardando graficas en: %s\n', carpeta_plots);

% Figura 1: CID bruto y neto
fig1 = figure('Name', 'CID vs frame', 'Position', [100 100 1000 600]);
subplot(2,1,1);
plot(frames_idx(validos), CID_bruto(validos), 'b-', 'LineWidth', 0.8);
xlabel('Numero de frame'); ylabel('CID bruto');
title('CID bruto (imagen enmascarada completa)');
grid on;
subplot(2,1,2);
plot(frames_idx(validos), CID_neto(validos), 'r-', 'LineWidth', 0.8);
xlabel('Numero de frame'); ylabel('CID neto');
title('CID neto (restando fondo real bg1)');
grid on;
exportgraphics(fig1, fullfile(carpeta_plots, 'CID_bruto_neto.png'), 'Resolution', 200);
fprintf('  Guardada: CID_bruto_neto.png\n');

% Figura 2: CID neto suavizado
ventana = max(10, round(N_frames_total * 0.005));
fig2 = figure('Name', 'CID suavizado', 'Position', [100 100 1000 400]);
CID_suavizado = movmean(CID_neto(validos), ventana, 'omitnan');
plot(frames_idx(validos), CID_neto(validos), '-', 'LineWidth', 0.5, ...
    'Color', [1 0.6 0.6]); hold on;
plot(frames_idx(validos), CID_suavizado, 'k-', 'LineWidth', 2);
xlabel('Numero de frame'); ylabel('CID neto');
title(sprintf('CID neto suavizado (ventana=%d frames)', ventana));
legend('CID por frame', sprintf('Media movil (%d frames)', ventana), ...
    'Location', 'best');
grid on;
exportgraphics(fig2, fullfile(carpeta_plots, 'CID_suavizado.png'), 'Resolution', 200);
fprintf('  Guardada: CID_suavizado.png\n');

fprintf('\nTodas las figuras guardadas en: %s\n', carpeta_plots);

%% =========================================================
%  FUNCIONES AUXILIARES
%% =========================================================

function img = leer_gris(ruta)
    % Lee una imagen y la convierte a escala de grises en double.
    raw = imread(ruta);
    if size(raw, 3) == 3
        img = double(raw(:,:,1)) * 0.299 + ...
              double(raw(:,:,2)) * 0.587 + ...
              double(raw(:,:,3)) * 0.114;
    elseif size(raw, 3) == 1
        img = double(raw);
    else
        img = double(raw(:,:,1));
    end
end


function bytes_out = zlib_compress(data_uint8)
    % Comprime usando zlib (Deflate = LZ77 + Huffman), igual que .zip.
    % Requiere Java, disponible en todas las instalaciones de MATLAB.
    import java.util.zip.DeflaterOutputStream
    import java.io.ByteArrayOutputStream
    baos     = ByteArrayOutputStream();
    deflater = DeflaterOutputStream(baos);
    deflater.write(data_uint8, 0, numel(data_uint8));
    deflater.close();
    bytes_out = typecast(baos.toByteArray(), 'uint8');
end