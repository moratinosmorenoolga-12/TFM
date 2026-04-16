clear all; close all; clc;

%%**REPETIR CON N=1000, N=500, N=5000 y tam_img=1000 (anteriores con 500)

N = 200;               % Número total de partículas
tam_img = 1000;          % Tamaño de la imagen en píxeles (5000x5000)
radio_particula = 2;     % Radio de cada partícula en píxeles

fprintf('Número de partículas: %d\n', N);
fprintf('Tamaño de imagen: %d x %d píxeles\n', tam_img, tam_img);
fprintf('Radio de partícula: %d píxeles\n\n', radio_particula);

% Crear directorio para guardar imágenes
if ~exist('imagenes', 'dir')
    mkdir('imagenes');
end

%% IMAGEN DE FONDO (BLANCA)
fprintf('Generando imagen de fondo...\n');
fondo = ones(tam_img, tam_img);
imwrite(fondo, 'imagenes/fondo.tif', 'Compression', 'none');

%% GENERAR DISTRIBUCIÓN COMPLETAMENTE ALEATORIA
fprintf('Generando distribución aleatoria...\n');
tic;

% Generar posiciones aleatorias para todas las partículas
rng(42); % Semilla para reproducibilidad
x_aleatorio = randi([radio_particula+1, tam_img-radio_particula], N, 1);
y_aleatorio = randi([radio_particula+1, tam_img-radio_particula], N, 1);

% Dibujar todas las partículas de una vez
img_aleatoria = ones(tam_img, tam_img);
img_aleatoria = dibujar_particulas_vectorizado(img_aleatoria, x_aleatorio, y_aleatorio, radio_particula);

% Guardar la imagen
imwrite(img_aleatoria, 'imagenes/aleatoria.tif', 'Compression', 'none' );
fprintf('  Tiempo: %.2f segundos\n', toc);

%% GENERAR RED CUADRADA PERFECTA (LATTICE)
fprintf('Generando red cuadrada...\n');
tic;

% Calcular cuántas partículas caben por lado
n_lado = ceil(sqrt(N));
espaciado = floor(tam_img / (n_lado + 1));

% Pre-asignar arrays de posiciones
x_red = zeros(N, 1);
y_red = zeros(N, 1);

% Generar todas las posiciones de la red
contador = 0;
for i = 1:n_lado
    for j = 1:n_lado
        if contador >= N
            break;
        end
        contador = contador + 1;
        x_red(contador) = espaciado * i;
        y_red(contador) = espaciado * j;
    end
    if contador >= N
        break;
    end
end

% Recortar a las N partículas efectivamente colocadas
x_red = x_red(1:contador);
y_red = y_red(1:contador);

% Dibujar todas las partículas de una vez
img_red = ones(tam_img, tam_img);
img_red = dibujar_particulas_vectorizado(img_red, x_red, y_red, radio_particula);

% Guardar la imagen
imwrite(img_red, 'imagenes/red.tif', 'Compression', 'none');
fprintf('  Tiempo: %.2f segundos\n', toc);

%% GENERAR IMÁGENES INTERMEDIAS CON M SUBGRUPOS
valores_M = [1, 5, 10, 20, 50, 100, 200];

fprintf('\nGenerando %d imágenes intermedias\n', length(valores_M));
imagenes_intermedias = cell(length(valores_M), 1);

for idx = 1:length(valores_M)
    M = valores_M(idx);
    particulas_por_grupo = floor(N / M);
    
    fprintf('M = %3d: %d subgrupos con %d partículas cada uno', M, M, particulas_por_grupo);
    tic;
    
    % Pre-asignar arrays de posiciones (con margen extra)
    x_todas = zeros(M * particulas_por_grupo, 1);
    y_todas = zeros(M * particulas_por_grupo, 1);
    
    idx_global = 1;
    
    % Para cada subgrupo
    for m = 1:M
        % Crear una pequeña red cuadrada
        n_lado_peq = ceil(sqrt(particulas_por_grupo));
        espaciado_local = 3 * radio_particula;  % Espaciado dentro del subgrupo
        
        % Posición aleatoria para este subgrupo
        tam_subgrupo = n_lado_peq * espaciado_local;
        x_offset = randi([tam_subgrupo, tam_img - tam_subgrupo]);
        y_offset = randi([tam_subgrupo, tam_img - tam_subgrupo]);
        
        % Generar todas las posiciones del subgrupo usando meshgrid
        [i_grid, j_grid] = meshgrid(1:n_lado_peq, 1:n_lado_peq);
        x_grupo = x_offset + i_grid(:) * espaciado_local;
        y_grupo = y_offset + j_grid(:) * espaciado_local;
        
        % Filtrar por límites
        validos = (x_grupo > radio_particula) & (x_grupo < tam_img - radio_particula) & ...
                  (y_grupo > radio_particula) & (y_grupo < tam_img - radio_particula);
        
        x_grupo = x_grupo(validos);
        y_grupo = y_grupo(validos);
        
        % Tomar solo las partículas necesarias
        n_tomar = min(length(x_grupo), particulas_por_grupo);
        
        if n_tomar > 0
            x_todas(idx_global:idx_global+n_tomar-1) = x_grupo(1:n_tomar);
            y_todas(idx_global:idx_global+n_tomar-1) = y_grupo(1:n_tomar);
            idx_global = idx_global + n_tomar;
        end
    end
    
    % Recortar arrays al tamaño real usado
    x_todas = x_todas(1:idx_global-1);
    y_todas = y_todas(1:idx_global-1);
    
    % Dibujar todas las partículas de una vez
    img_temp = ones(tam_img, tam_img);
    img_temp = dibujar_particulas_vectorizado(img_temp, x_todas, y_todas, radio_particula);
    
    % Guardar imagen
    imagenes_intermedias{idx} = img_temp;
    nombre_archivo = sprintf('imagenes/intermedia_M%03d.tif', M);
    imwrite(img_temp, nombre_archivo, 'Compression', 'none');
    
    fprintf(' - Tiempo: %.2f segundos\n', toc);
end

fprintf('\n¡Proceso completado!\n');

%% FUNCIÓN AUXILIAR: DIBUJAR MÚLTIPLES PARTÍCULAS (VECTORIZADO)
function img = dibujar_particulas_vectorizado(img, x_coords, y_coords, radio)
    % Esta función dibuja múltiples círculos negros (partículas) en la imagen
    % de forma vectorizada para mayor eficiencia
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
    
    % Crear una cuadrícula de coordenadas una sola vez
    [X, Y] = meshgrid(1:ancho, 1:alto);
    
    % Crear máscara acumulativa
    mascara_total = false(alto, ancho);
    
    % Para cada partícula, añadir su máscara
    for i = 1:length(x_coords)
        mascara = (X - x_coords(i)).^2 + (Y - y_coords(i)).^2 <= radio^2;
        mascara_total = mascara_total | mascara;
    end
    
    % Pintar de negro (0) todos los píxeles dentro de las partículas
    img(mascara_total) = 0;
end