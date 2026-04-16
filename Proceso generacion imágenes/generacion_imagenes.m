clear all; close all; clc;

%% BUCLE PRINCIPAL SOBRE VALORES DE N
% Para cada N se generan:
%   - imagen de fondo (blanca)
%   - imagen aleatoria
%   - imagen de red cuadrada (lattice)
%   - imágenes intermedias con M subgrupos, incluyendo M=N

valores_N = [200, 500, 1000, 5000];

for n_idx = 1:length(valores_N)

    N = valores_N(n_idx);          % Número total de partículas
    tam_img = 1000;                % Tamaño de la imagen en píxeles
    radio_particula = 2;           % Radio de cada partícula en píxeles

    fprintf('================================================\n');
    fprintf('Procesando N = %d\n', N);
    fprintf('Tamaño de imagen: %d x %d píxeles\n', tam_img, tam_img);
    fprintf('Radio de partícula: %d píxeles\n\n', radio_particula);

    % Crear directorio específico para este valor de N
    carpeta = sprintf('imagenes_N%d', N);
    if ~exist(carpeta, 'dir')
        mkdir(carpeta);
    end

    %% IMAGEN DE FONDO (BLANCA)
    fprintf('Generando imagen de fondo...\n');
    fondo = ones(tam_img, tam_img);
    imwrite(fondo, fullfile(carpeta, 'fondo.tif'), 'Compression', 'none');

    %% GENERAR DISTRIBUCIÓN COMPLETAMENTE ALEATORIA
    fprintf('Generando distribución aleatoria...\n');
    tic;

    % Semilla reproducible pero distinta para cada N
    rng(42 + N);
    x_aleatorio = randi([radio_particula+1, tam_img-radio_particula], N, 1);
    y_aleatorio = randi([radio_particula+1, tam_img-radio_particula], N, 1);

    img_aleatoria = ones(tam_img, tam_img);
    img_aleatoria = dibujar_particulas_vectorizado(img_aleatoria, ...
                        x_aleatorio, y_aleatorio, radio_particula);

    imwrite(img_aleatoria, fullfile(carpeta, 'aleatoria.tif'), 'Compression', 'none');
    fprintf('  Tiempo: %.2f segundos\n', toc);

    %% GENERAR RED CUADRADA PERFECTA (LATTICE)
    fprintf('Generando red cuadrada...\n');
    tic;

    n_lado = ceil(sqrt(N));
    espaciado = floor(tam_img / (n_lado + 1));

    x_red = zeros(N, 1);
    y_red = zeros(N, 1);

    contador = 0;
    for i = 1:n_lado
        for j = 1:n_lado
            if contador >= N, break; end
            contador = contador + 1;
            x_red(contador) = espaciado * i;
            y_red(contador) = espaciado * j;
        end
        if contador >= N, break; end
    end

    x_red = x_red(1:contador);
    y_red = y_red(1:contador);

    img_red = ones(tam_img, tam_img);
    img_red = dibujar_particulas_vectorizado(img_red, x_red, y_red, radio_particula);

    imwrite(img_red, fullfile(carpeta, 'red.tif'), 'Compression', 'none');
    fprintf('  Tiempo: %.2f segundos\n', toc);

    %% GENERAR IMÁGENES INTERMEDIAS CON M SUBGRUPOS
    % Se incluye M=N (cada partícula es su propio subgrupo de 1)
    % además de los valores estándar menores que N.
    valores_M_base = [1, 5, 10, 20, 50, 100, 200, 500, 1000, 5000];

    % Filtrar: solo M <= N y añadir M=N si no estaba ya
    valores_M = unique([valores_M_base(valores_M_base <= N), N]);

    fprintf('\nGenerando %d imágenes intermedias para N=%d\n', ...
            length(valores_M), N);

    for idx = 1:length(valores_M)
        M = valores_M(idx);
        particulas_por_grupo = floor(N / M);

        % Si M=N cada subgrupo tiene 1 partícula (caso límite: máximo desorden
        % con estructura de subgrupos → equivalente a distribución de puntos
        % individuales colocados aleatoriamente, pero en subgrupos de 1)
        if particulas_por_grupo < 1
            fprintf('M = %4d: omitido (M > N)\n', M);
            continue;
        end

        fprintf('M = %4d: %d subgrupos con %d partícula(s) cada uno', ...
                M, M, particulas_por_grupo);
        tic;

        % Pre-asignar arrays de posiciones
        x_todas = zeros(M * particulas_por_grupo, 1);
        y_todas = zeros(M * particulas_por_grupo, 1);

        idx_global = 1;

        for m = 1:M
            n_lado_peq = ceil(sqrt(particulas_por_grupo));
            espaciado_local = 3 * radio_particula;

            tam_subgrupo = n_lado_peq * espaciado_local;

            % Proteger contra tam_subgrupo demasiado grande
            margen = max(tam_subgrupo, radio_particula + 1);
            lim_sup = tam_img - margen;
            if lim_sup <= margen
                lim_sup = margen + 1;
            end

            x_offset = randi([margen, lim_sup]);
            y_offset = randi([margen, lim_sup]);

            [i_grid, j_grid] = meshgrid(1:n_lado_peq, 1:n_lado_peq);
            x_grupo = x_offset + i_grid(:) * espaciado_local;
            y_grupo = y_offset + j_grid(:) * espaciado_local;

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

        x_todas = x_todas(1:idx_global-1);
        y_todas = y_todas(1:idx_global-1);

        img_temp = ones(tam_img, tam_img);
        img_temp = dibujar_particulas_vectorizado(img_temp, x_todas, y_todas, radio_particula);

        % Nombrar el archivo: si M==N se añade etiqueta '_MigualN'
        if M == N
            nombre_archivo = fullfile(carpeta, ...
                sprintf('intermedia_M%04d_MigualN.tif', M));
        else
            nombre_archivo = fullfile(carpeta, ...
                sprintf('intermedia_M%04d.tif', M));
        end

        imwrite(img_temp, nombre_archivo, 'Compression', 'none');
        fprintf(' - Tiempo: %.2f segundos\n', toc);
    end

    fprintf('\nN = %d completado.\n\n', N);
end

fprintf('================================================\n');
fprintf('¡Proceso completado para todos los valores de N!\n');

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