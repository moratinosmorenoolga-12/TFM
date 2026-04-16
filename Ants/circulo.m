%% DIAGNÓSTICO DE CÍRCULO — ejecutar ANTES de cid_hormigas.m
% Muestra la imagen con distintos radios para que puedas elegir
% los valores correctos de cx_manual, cy_manual y r_manual.
clear all; close all; clc;

carpeta = 'D:/Dense Ants in 4.5 cm cell/20.09.01 .81g';
img = imread(fullfile(carpeta, 'Image_0001.jpg'));
if size(img,3) == 3, img = rgb2gray(img); end
[H, W] = size(img);
fprintf('Tamaño imagen: %d x %d px\n', H, W);

%% --- Mostrar imagen con centro y radio estimados --------
% Centro: mitad de la imagen
cx_est = W / 2;
cy_est = H / 2;

% Radio: 50% del lado menor (ajusta si la placa es más grande o pequeña)
r_est  = round(min(H, W) * 0.5);

fprintf('Centro estimado: (%.0f, %.0f)\n', cx_est, cy_est);
fprintf('Radio estimado:  %d px\n', r_est);
fprintf('Lado Hilbert resultante: %d px\n', 2^floor(log2(2*r_est / sqrt(2))));

%% --- Dibujar círculo y recorte sobre la imagen ----------
figure('Name', 'Diagnóstico de círculo', 'Position', [50 50 900 700]);
imshow(img); hold on; title('Ajusta cx, cy y r hasta que el círculo cubra la placa');

% Dibujar el círculo estimado en rojo
theta = linspace(0, 2*pi, 500);
plot(cx_est + r_est*cos(theta), cy_est + r_est*sin(theta), 'r-', 'LineWidth', 2);

% Calcular y dibujar el recorte Hilbert en azul
lado = 2^floor(log2(r_est * sqrt(2)));
x1 = round(cx_est - lado/2);  x2 = x1 + lado - 1;
y1 = round(cy_est - lado/2);  y2 = y1 + lado - 1;
x1 = max(1,x1); x2 = min(W,x2); y1 = max(1,y1); y2 = min(H,y2);
rectangle('Position', [x1, y1, x2-x1, y2-y1], 'EdgeColor', 'b', 'LineWidth', 2);

% Marcar el centro
plot(cx_est, cy_est, 'r+', 'MarkerSize', 20, 'LineWidth', 2);

legend(sprintf('Círculo r=%d', r_est), ...
       sprintf('Recorte Hilbert %dx%d', lado, lado), ...
       'Location', 'southeast');

%% --- Instrucciones -------------------------------------------
fprintf('\n=== INSTRUCCIONES ===\n');
fprintf('1. Mira si el círculo rojo rodea bien la placa.\n');
fprintf('2. Mira si el recorte azul está centrado y es grande.\n');
fprintf('3. Si no encaja, ajusta estos valores en cid_hormigas.m:\n\n');
fprintf('   cx_manual = %.0f;  %% columna del centro\n', cx_est);
fprintf('   cy_manual = %.0f;  %% fila del centro\n', cy_est);
fprintf('   r_manual  = %d;   %% radio en píxeles\n\n', r_est);
fprintf('4. Para el radio, prueba valores entre %d y %d\n', ...
    round(min(H,W)*0.40), round(min(H,W)*0.48));
fprintf('   Un radio mayor → recorte más grande → más información.\n');
fprintf('   Máximo posible para imagen %dx%d: r=%d → lado=%d\n', ...
    H, W, round(min(H,W)*0.48), 2^floor(log2(round(min(H,W)*0.48)*sqrt(2))));
