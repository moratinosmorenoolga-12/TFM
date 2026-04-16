%% =========================================================
%  CREAR VÍDEO A PARTIR DE LOS 40116 FRAMES DE HORMIGAS
% =========================================================
clear all; close all; clc;

%% --- PARÁMETROS CONFIGURABLES ----------------------------
carpeta_imagenes = 'D:/Dense Ants in 4.5 cm cell/20.09.01 .81g';
archivo_video    = 'D:/Dense Ants in 4.5 cm cell/20.09.01 .81g/video_hormigas.avi';
N_frames_total   = 40500;
fps              = 30;     % fotogramas por segundo del vídeo resultante
                           % 30 fps → vídeo de ~22 minutos
                           % 60 fps → vídeo de ~11 minutos

%% --- VERIFICAR CARPETA -----------------------------------
if ~isfolder(carpeta_imagenes)
    error('Carpeta no encontrada: %s', carpeta_imagenes);
end

%% --- DETECTAR FORMATO DE NOMBRE AUTOMÁTICAMENTE ----------
ficheros_jpg = dir(fullfile(carpeta_imagenes, '*.jpg'));
if isempty(ficheros_jpg)
    error('No se encontraron archivos .jpg en la carpeta.');
end

nombre_ejemplo  = ficheros_jpg(1).name;
[~, sin_ext, ~] = fileparts(nombre_ejemplo);
tok             = regexp(sin_ext, '^(.*?)(\d+)$', 'tokens');
prefijo         = tok{1}{1};
n_digitos       = length(tok{1}{2});
fmt_num         = sprintf('%%0%dd', n_digitos);   % → '%04d'

fprintf('Formato detectado: "%s" + %d dígitos\n', prefijo, n_digitos);
fprintf('Ejemplo: %s\n\n', nombre_ejemplo);

%% --- LEER PRIMER FRAME PARA OBTENER DIMENSIONES ----------
ruta_1  = fullfile(carpeta_imagenes, [prefijo, sprintf(fmt_num, 1), '.jpg']);
frame_1 = imread(ruta_1);
[H, W, C] = size(frame_1);
fprintf('Tamaño de cada frame: %d x %d px, %d canal(es)\n', H, W, C);

%% --- CREAR EL OBJETO VÍDEO -------------------------------
% VideoWriter sin toolboxes — usa el codec Motion JPEG (disponible siempre)
v = VideoWriter(archivo_video, 'Motion JPEG AVI');
v.FrameRate = fps;
v.Quality   = 85;   % calidad JPEG del vídeo (0-100), 85 es buen equilibrio
open(v);

fprintf('Creando vídeo: %s\n', archivo_video);
fprintf('FPS: %d  →  Duración estimada: %.1f minutos\n\n', ...
    fps, N_frames_total / fps / 60);

%% --- BUCLE: AÑADIR CADA FRAME AL VÍDEO ------------------
t_inicio = tic;

for i = 1:N_frames_total

    ruta = fullfile(carpeta_imagenes, [prefijo, sprintf(fmt_num, i), '.jpg']);

    % Saltar si el archivo no existe
    if ~isfile(ruta)
        fprintf('  AVISO: frame %d no encontrado, se omite.\n', i);
        continue;
    end

    % Leer frame
    frame = imread(ruta);

    % Si es escala de grises (1 canal), convertir a RGB para el vídeo
    % VideoWriter requiere imágenes RGB (3 canales)
    if size(frame, 3) == 1
        frame = repmat(frame, [1, 1, 3]);
    end

    % Escribir frame en el vídeo
    writeVideo(v, frame);

    % Progreso cada 1000 frames
    if mod(i, 1000) == 0 || i == N_frames_total
        t_el      = toc(t_inicio);
        vel       = i / t_el;
        restantes = N_frames_total - i;
        eta_s     = restantes / max(vel, 0.001);
        fprintf('  [%6d/%d]  vel=%.0f fr/s  ETA=%dm%02ds\n', ...
            i, N_frames_total, vel, floor(eta_s/60), mod(round(eta_s),60));
    end

end

%% --- CERRAR Y GUARDAR ------------------------------------
close(v);

t_total = toc(t_inicio);
info    = dir(archivo_video);
tam_gb  = info.bytes / 1e9;

fprintf('\n=== VÍDEO CREADO ===\n');
fprintf('Archivo : %s\n',   archivo_video);
fprintf('Tamaño  : %.2f GB\n', tam_gb);
fprintf('Duración: %.1f minutos a %d fps\n', N_frames_total/fps/60, fps);
fprintf('Tiempo de proceso: %.1f minutos\n', t_total/60);