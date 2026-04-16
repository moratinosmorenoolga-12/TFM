clear all; close all; clc;

%% GENERACIÓN DE 10 IMÁGENES CON N=1000, M=10 SUBGRUPOS
% Cada imagen tiene los 10 subgrupos en posiciones aleatorias distintas.
% Cada subgrupo contiene N/M = 100 partículas en red cuadrada local.

N               = 1000;       % Número total de partículas
M               = 10;         % Número de subgrupos
particulas_por_grupo = N / M; % = 100 partículas por subgrupo
num_imagenes    = 50;         % Número de imágenes a generar
tam_img         = 1000;       % Tamaño de la imagen en píxeles
radio_particula = 2;          % Radio de cada partícula en píxeles

fprintf('================================================\n');
fprintf('Generando %d imágenes con N=%d, M=%d subgrupos\n', ...
        num_imagenes, N, M);
fprintf('Partículas por subgrupo: %d\n', particulas_por_grupo);
fprintf('Tamaño de imagen: %d x %d píxeles\n', tam_img, tam_img);
fprintf('Radio de partícula: %d píxeles\n\n', radio_particula);

% Crear directorio de salida
carpeta = sprintf('imagenes_subgrupos_N%d_M%d', N, M);
if ~exist(carpeta, 'dir')
    mkdir(carpeta);
end

%% PARÁMETROS DE LA RED LOCAL DE CADA SUBGRUPO
n_lado_peq     = ceil(sqrt(particulas_por_grupo));  % = 10
espaciado_local = 3 * radio_particula;              % = 6 píxeles entre partículas
tam_subgrupo    = n_lado_peq * espaciado_local;     % tamaño total del subgrupo

fprintf('Red local por subgrupo: %d x %d partículas\n', n_lado_peq, n_lado_peq);
fprintf('Espaciado local: %d píxeles\n', espaciado_local);
fprintf('Tamaño del subgrupo: %d x %d píxeles\n\n', tam_subgrupo, tam_subgrupo);

% Precomputar la rejilla local (desplazamientos relativos dentro del subgrupo)
[i_grid, j_grid] = meshgrid(1:n_lado_peq, 1:n_lado_peq);
dx_local = i_grid(:) * espaciado_local;  % desplazamientos en X
dy_local = j_grid(:) * espaciado_local;  % desplazamientos en Y

%% IMAGEN DE FONDO (BLANCA)
fprintf('Generando imagen de fondo...\n');
fondo = ones(tam_img, tam_img);
imwrite(fondo, fullfile(carpeta, 'fondo.tif'), 'Compression', 'none');
fprintf('Fondo guardado.\n\n');

%% IMAGEN CON DISTRIBUCIÓN COMPLETAMENTE ALEATORIA
fprintf('Generando imagen aleatoria...\n');
rng(42 + N);
x_aleatorio = randi([radio_particula+1, tam_img-radio_particula], N, 1);
y_aleatorio = randi([radio_particula+1, tam_img-radio_particula], N, 1);

img_aleatoria = ones(tam_img, tam_img);
img_aleatoria = dibujar_particulas_vectorizado(img_aleatoria, ...
                    x_aleatorio, y_aleatorio, radio_particula);

imwrite(img_aleatoria, fullfile(carpeta, 'aleatoria.tif'), 'Compression', 'none');
fprintf('Imagen aleatoria guardada.\n\n');

%% BUCLE SOBRE LAS 10 IMÁGENES
for img_idx = 1:num_imagenes

    fprintf('Generando imagen %2d/%d ... ', img_idx, num_imagenes);
    tic;

    % Semilla distinta para cada imagen (reproducible)
    rng(100 + img_idx);

    x_todas = zeros(N, 1);
    y_todas = zeros(N, 1);
    idx_global = 1;

    for m = 1:M
        % Margen para que el subgrupo quepa dentro de la imagen
        margen = tam_subgrupo + radio_particula + 1;
        lim_sup = tam_img - margen;

        if lim_sup <= margen
            lim_sup = margen + 1;
        end

        % Posición aleatoria del origen del subgrupo
        x_offset = randi([margen, lim_sup]);
        y_offset = randi([margen, lim_sup]);

        % Posiciones absolutas de las partículas del subgrupo
        x_grupo = x_offset + dx_local;
        y_grupo = y_offset + dy_local;

        % Filtrar partículas que caigan fuera de la imagen
        validos = (x_grupo > radio_particula) & ...
                  (x_grupo < tam_img - radio_particula) & ...
                  (y_grupo > radio_particula) & ...
                  (y_grupo < tam_img - radio_particula);

        x_grupo = x_grupo(validos);
        y_grupo = y_grupo(validos);

        n_tomar = min(length(x_grupo), particulas_por_grupo);

        if n_tomar > 0
            x_todas(idx_global:idx_global+n_tomar-1) = x_grupo(1:n_tomar);
            y_todas(idx_global:idx_global+n_tomar-1) = y_grupo(1:n_tomar);
            idx_global = idx_global + n_tomar;
        end
    end

    % Recortar al número real de partículas colocadas
    x_todas = x_todas(1:idx_global-1);
    y_todas = y_todas(1:idx_global-1);

    % Crear imagen blanca y dibujar partículas
    img = ones(tam_img, tam_img);
    img = dibujar_particulas_vectorizado(img, x_todas, y_todas, radio_particula);

    % Guardar imagen
    nombre_archivo = fullfile(carpeta, ...
        sprintf('imagen_%02d_N%d_M%d.tif', img_idx, N, M));
    imwrite(img, nombre_archivo, 'Compression', 'none');

    fprintf('%.2f s  |  Partículas colocadas: %d/%d\n', toc, idx_global-1, N);
end

fprintf('\n================================================\n');
fprintf('¡Proceso completado! Imágenes guardadas en: %s\n', carpeta);

%% FUNCIÓN AUXILIAR: DIBUJAR MÚLTIPLES PARTÍCULAS (VECTORIZADO)
function img = dibujar_particulas_vectorizado(img, x_coords, y_coords, radio)
    % Dibuja múltiples círculos negros (partículas) en la imagen
    % de forma vectorizada.
    %
    % Parámetros:
    %   img      - Matriz de la imagen (valores entre 0 y 1)
    %   x_coords - Vector con coordenadas X de los centros
    %   y_coords - Vector con coordenadas Y de los centros
    %   radio    - Radio de las partículas en píxeles
    %
    % Retorna:
    %   img      - Imagen con las partículas dibujadas

    [alto, ancho] = size(img);
    [X, Y] = meshgrid(1:ancho, 1:alto);

    mascara_total = false(alto, ancho);

    for i = 1:length(x_coords)
        mascara = (X - x_coords(i)).^2 + (Y - y_coords(i)).^2 <= radio^2;
        mascara_total = mascara_total | mascara;
    end

    img(mascara_total) = 0;
end