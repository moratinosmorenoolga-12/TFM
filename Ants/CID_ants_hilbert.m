%% =========================================================
%  CID DE IMAGENES DE HORMIGAS — HILBERT SCAN COMPLETO
%
%  Estrategia:
%  1. Leer cada imagen (816x808) y rellenar con padding de
%     valor constante 128 hasta 1024x1024
%  2. Aplicar Hilbert scan → secuencia 1D de 1024^2 pixeles
%  3. Comprimir con zlib (LZ77 + Huffman)
%  4. Hacer lo mismo con la imagen de fondo bg2.jpg
%  5. CID_neto = (comprimido_imagen - comprimido_bg2) / L
%
%  El padding es identico en todas las imagenes Y en bg2,
%  por lo que se cancela exactamente al restar.
%  No se necesita calculo de circulo ni mascara.
% =========================================================
clear all; close all; clc;
clear functions;

%% --- PARAMETROS CONFIGURABLES ----------------------------
carpeta_imagenes = 'D:/Dense Ants in 4.5 cm cell/20.09.01 .81g';
N_frames_total   = 40502;
archivo_csv      = 'D:/Dense Ants in 4.5 cm cell/20.09.01 .81g/resultados_CID_Hilbert.csv';
mostrar_debug    = true;
guardar_cada_N   = 500;

% Carpeta donde se guardan las figuras (directorio actual de MATLAB)
carpeta_plots = fullfile(pwd, 'plots_hormigas_Hilbert');

% Imagen de fondo real: placa vacia limpia (bg2 = imagen clara y uniforme)
ruta_fondo_real = 'D:/Dense Ants in 4.5 cm cell/20.09.01 .81g/plots/bg2.jpg';

% Tamaño del padding: potencia de 2 >= max(H, W) de la imagen
% Para imagenes 816x808 → 1024x1024
LADO_HILBERT = 1024;

% Valor del padding (0-255). 128 = gris medio.
% Al ser identico en imagen y fondo, se cancela al restar.
VALOR_PADDING = 100;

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
if isempty(tok)
    error('No se detecta formato numerico en: %s', nombre_ejemplo);
end
prefijo   = tok{1}{1};
n_digitos = length(tok{1}{2});
extension = '.jpg';
fmt_num   = sprintf('%%0%dd', n_digitos);
fprintf('Formato: "%s" + %d digitos (ej: %s)\n', prefijo, n_digitos, nombre_ejemplo);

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

%% --- VERIFICAR QUE LAS IMAGENES CABEN EN EL PADDING -----
img0 = leer_gris(ruta_primer);
[H_orig, W_orig] = size(img0);
fprintf('Tamano imagen original: %d x %d px\n', H_orig, W_orig);

if H_orig > LADO_HILBERT || W_orig > LADO_HILBERT
    error(['La imagen (%dx%d) no cabe en el padding de %dx%d.\n' ...
           'Aumenta LADO_HILBERT a la potencia de 2 siguiente.'], ...
           H_orig, W_orig, LADO_HILBERT, LADO_HILBERT);
end
fprintf('Padding: %dx%d con valor=%d (cancelado al restar bg2)\n', ...
    LADO_HILBERT, LADO_HILBERT, VALOR_PADDING);

% L = numero total de pixeles tras padding (denominador del CID)
L = LADO_HILBERT^2;
fprintf('L (denominador CID) = %d pixeles (%dx%d)\n\n', ...
    L, LADO_HILBERT, LADO_HILBERT);

%% --- PRECOMPUTAR ORDEN DEL HILBERT SCAN ------------------
% Se calcula una sola vez y se reutiliza para todos los frames
fprintf('Precalculando Hilbert scan %dx%d...\n', LADO_HILBERT, LADO_HILBERT);
orden_hilbert = calcular_orden_hilbert(LADO_HILBERT);
fprintf('  Hilbert scan listo (%d indices)\n\n', length(orden_hilbert));

%% --- CARGAR Y COMPRIMIR FONDO REAL (bg2.jpg) -------------
fprintf('Cargando fondo real: %s\n', ruta_fondo_real);
if ~isfile(ruta_fondo_real)
    error('No se encuentra el fondo: %s', ruta_fondo_real);
end

bg_raw = leer_gris(ruta_fondo_real);

% Redimensionar si el fondo tiene distinto tamaño que las imagenes
if size(bg_raw,1) ~= H_orig || size(bg_raw,2) ~= W_orig
    fprintf('  Redimensionando fondo de [%dx%d] a [%dx%d]...\n', ...
        size(bg_raw,1), size(bg_raw,2), H_orig, W_orig);
    bg_raw = imresize(bg_raw, [H_orig, W_orig]);
end

% Aplicar padding al fondo
bg_padded = aplicar_padding(bg_raw, LADO_HILBERT, VALOR_PADDING);

% Hilbert scan + compresion del fondo
bg_seq      = bg_padded(orden_hilbert);
L_fondo_zip = length(zlib_compress(bg_seq(:)));
fprintf('  Tamano comprimido del fondo: %d bytes\n', L_fondo_zip);
fprintf('  CID del fondo = %.6f\n\n', L_fondo_zip / L);

%% --- DEBUG: mostrar primer frame -------------------------
if mostrar_debug
    % Aplicar padding al primer frame para visualizar
    img0_padded = aplicar_padding(img0, LADO_HILBERT, VALOR_PADDING);

    fig_debug = figure('Name', 'Debug: Hilbert scan con padding', ...
        'Position', [50 50 1400 400]);

    subplot(1,4,1);
    imshow(uint8(img0));
    title(sprintf('Original (%dx%d)', H_orig, W_orig));

    subplot(1,4,2);
    imshow(uint8(img0_padded));
    title(sprintf('Con padding (%dx%d)', LADO_HILBERT, LADO_HILBERT));

    subplot(1,4,3);
    imshow(uint8(bg_padded));
    title('Fondo bg2 con padding');

    subplot(1,4,4);
    diff_img   = double(img0_padded) - double(bg_padded);
    diff_norm  = (diff_img - min(diff_img(:))) / ...
                 (max(diff_img(:)) - min(diff_img(:))) * 255;
    imshow(uint8(round(diff_norm)));
    title('Diferencia imagen - fondo');

    drawnow;

    if ~isfolder(carpeta_plots), mkdir(carpeta_plots); end
    exportgraphics(fig_debug, fullfile(carpeta_plots, 'debug_padding.png'), ...
        'Resolution', 150);
    fprintf('Figura debug guardada en: %s\n\n', carpeta_plots);
end

%% --- INICIALIZAR ARRAYS ----------------------------------
CID_bruto = zeros(N_frames_total, 1);
CID_neto  = zeros(N_frames_total, 1);

%% --- REANUDAR DESDE DONDE SE DEJO -----------------------
frame_inicio = 1;
if isfile(archivo_csv)
    fprintf('CSV existente detectado. Cargando progreso...\n');
    T_prev = readtable(archivo_csv);
    n_prev = height(T_prev);
    if n_prev > 0 && n_prev < N_frames_total
        CID_bruto(1:n_prev) = T_prev.CID_bruto;
        CID_neto(1:n_prev)  = T_prev.CID_neto;
        frame_inicio = n_prev + 1;
        fprintf('  Reanudando desde frame %d\n\n', frame_inicio);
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
fprintf('Nucleos: %d fisicos, %d workers (limite licencia)\n', ...
    n_fisicos, max_workers);
if isempty(gcp('nocreate'))
    parpool('local', n_nucleos);
    fprintf('Pool de %d workers abierto.\n\n', n_nucleos);
else
    fprintf('Pool ya abierto (%d workers).\n\n', gcp('nocreate').NumWorkers);
end

%% --- BUCLE PRINCIPAL: CID POR FRAME (paralelo) -----------
fprintf('Procesando frames %d a %d en paralelo...\n', ...
    frame_inicio, N_frames_total);

% Variables locales para los workers
carpeta_loc   = carpeta_imagenes;
nombres_loc   = nombres_frames;
orden_loc     = orden_hilbert;
L_fondo_loc   = L_fondo_zip;
L_loc         = L;
LADO_loc      = LADO_HILBERT;
VPAD_loc      = VALOR_PADDING;
H_loc         = H_orig;
W_loc         = W_orig;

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

    % 1. Leer imagen y convertir a gris
    img_i = leer_gris(ruta);

    % 2. Redimensionar si es necesario (por si algun frame tiene otro tamaño)
    if size(img_i,1) ~= H_loc || size(img_i,2) ~= W_loc
        img_i = imresize(img_i, [H_loc, W_loc]);
    end

    % 3. Aplicar padding hasta LADO_HILBERT x LADO_HILBERT
    img_padded = aplicar_padding(img_i, LADO_loc, VPAD_loc);
    img_uint8  = uint8(round(img_padded));

    % 4. Hilbert scan: reordenar pixeles segun la curva de Hilbert
    secuencia = img_uint8(orden_loc);

    % 5. Comprimir con zlib y calcular CID
    L_zip            = length(zlib_compress(secuencia(:)));
    CID_bruto_par(k) = L_zip / L_loc;
    CID_neto_par(k)  = (L_zip - L_fondo_loc) / L_loc;

end

% Volcar resultados al array principal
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
title(sprintf('CID bruto — Hilbert %dx%d + padding=%d', ...
    LADO_HILBERT, LADO_HILBERT, VALOR_PADDING));
grid on;
subplot(2,1,2);
plot(frames_idx(validos), CID_neto(validos), 'r-', 'LineWidth', 0.8);
xlabel('Numero de frame'); ylabel('CID neto');
title('CID neto (restando fondo real bg2)');
grid on;
exportgraphics(fig1, fullfile(carpeta_plots, 'CID_bruto_neto.png'), ...
    'Resolution', 200);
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
exportgraphics(fig2, fullfile(carpeta_plots, 'CID_suavizado.png'), ...
    'Resolution', 200);
fprintf('  Guardada: CID_suavizado.png\n');

fprintf('\nTodas las figuras guardadas en: %s\n', carpeta_plots);

%% =========================================================
%  FUNCIONES AUXILIARES
%% =========================================================

function img_out = aplicar_padding(img_double, lado, valor_pad)
    % Coloca la imagen en la esquina superior izquierda de una matriz
    % lado x lado rellena con valor_pad.
    % El padding es identico para todas las imagenes y para bg2,
    % por lo que se cancela al restar los CID.
    img_out = ones(lado, lado) * valor_pad;
    [H, W]  = size(img_double);
    img_out(1:H, 1:W) = img_double;
end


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


function orden = calcular_orden_hilbert(n)
    % Devuelve un vector de indices lineales que ordena los pixeles
    % de una imagen n x n segun la curva de Hilbert (Peano-Hilbert).
    % n debe ser potencia de 2.
    assert(n > 0 && mod(log2(n), 1) == 0, 'n debe ser potencia de 2');
    N2     = n * n;
    coords = zeros(N2, 2);
    for d = 0:(N2 - 1)
        [rx, ry]       = d2xy_hilbert(n, d);
        coords(d+1, :) = [ry+1, rx+1];
    end
    orden = sub2ind([n, n], coords(:,1), coords(:,2));
end


function [x, y] = d2xy_hilbert(n, d)
    x = 0;  y = 0;
    s = 1;  t = d;
    while s < n
        rx = bitand(floor(t / 2), 1);
        ry = bitand(bitxor(t, rx), 1);
        [x, y] = rot_hilbert(s, x, y, rx, ry);
        x = x + s * rx;
        y = y + s * ry;
        t = floor(t / 4);
        s = s * 2;
    end
end


function [x, y] = rot_hilbert(n, x, y, rx, ry)
    if ry == 0
        if rx == 1
            x = n - 1 - x;
            y = n - 1 - y;
        end
        tmp = x;
        x   = y;
        y   = tmp;
    end
end


function bytes_out = zlib_compress(data_uint8)
    % Comprime con zlib (Deflate = LZ77 + Huffman), igual que .zip.
    import java.util.zip.DeflaterOutputStream
    import java.io.ByteArrayOutputStream
    baos     = ByteArrayOutputStream();
    deflater = DeflaterOutputStream(baos);
    deflater.write(data_uint8, 0, numel(data_uint8));
    deflater.close();
    bytes_out = typecast(baos.toByteArray(), 'uint8');
end