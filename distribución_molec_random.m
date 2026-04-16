% Semilla para reproducibilidad
rng(0);

% Parámetros geométricos de la molécula de agua (H2O)
d_OH = 1.4;          % Distancia O-H en Å
angulo_HOH = 104.5;   % Ángulo HOH en grados

theta = deg2rad(angulo_HOH/2);

% Coordenadas relativas de una molécula
O  = [0, 0];
H1 = [d_OH * cos(theta),  d_OH * sin(theta)];
H2 = [d_OH * cos(theta), -d_OH * sin(theta)];

% Parámetros de la distribución aleatoria
numMol = 30;          % Número de moléculas
xlimVals = [0 40];    % Rango del área donde se colocarán
ylimVals = [0 40];

% Plot general
figure;
hold on;
axis equal;
grid on;
xlabel('X (Å)');
ylabel('Y (Å)');
title('Distribución aleatoria de moléculas de agua (H_2O)');

% Dibujar cada molécula en una posición aleatoria
for i = 1:numMol
    
    % Generar desplazamiento aleatorio
    dx = xlimVals(1) + (xlimVals(2)-xlimVals(1)) * rand;
    dy = ylimVals(1) + (ylimVals(2)-ylimVals(1)) * rand;
    
    % Aplicar desplazamiento a la molécula
    Oi  = O  + [dx, dy];
    H1i = H1 + [dx, dy];
    H2i = H2 + [dx, dy];
    
    % Dibujar átomos
    scatter(Oi(1),  Oi(2),  20, [1 0 0], 'filled'); % Oxígeno rojo
    scatter(H1i(1), H1i(2), 10, [0 0 1], 'filled'); % Hidrógenos azules
    scatter(H2i(1), H2i(2), 10, [0 0 1], 'filled');
    
    % Dibujar enlaces
    plot([Oi(1), H1i(1)], [Oi(2), H1i(2)], 'k-', 'LineWidth', 2);
    plot([Oi(1), H2i(1)], [Oi(2), H2i(2)], 'k-', 'LineWidth', 2);
end

hold off;
% Convertir la figura a blanco y negro y guardarla
frame = getframe(gcf);
img = frame.cdata;
img_gray = rgb2gray(img);

imwrite(img_gray, 'moleculas_bw.png');
