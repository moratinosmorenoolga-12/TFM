% Cargar datos
compressed = readtable('/MATLAB Drive/TFM/tamanos_comprimidos_menos_fondo.csv', 'ReadRowNames', true);
original   = readtable('/MATLAB Drive/TFM/tamanos_originales.csv', 'ReadRowNames', true);

% Tamaño original (constante)
L = 1000600;

% Calcular CID
cid = compressed{:,:} / L;
rowNames = compressed.Properties.RowNames;
colNames = compressed.Properties.VariableNames; % {'imagenes_N_200','imagenes_N_500',...}

% Extraer los valores de N de los nombres de columna
N_values = cellfun(@(x) sscanf(x, 'imagenes_N_%d'), colNames); %sscanf lee un string con un formato dado y extrae el número

% Índices de filas
idx_aleatoria  = strcmp(rowNames, 'aleatoria.tif');
idx_red        = strcmp(rowNames, 'red.tif');
idx_intermedias = ~idx_aleatoria & ~idx_red;

% Extraer M de los nombres de las intermedias 
names_intermedias = rowNames(idx_intermedias);
M_intermedias = cellfun(@(x) sscanf(x, 'intermedia_M%d.tif'), names_intermedias);

% CID de intermedias e intermedias+aleatorias por columna (N)
figure; hold on;
colors = lines(length(N_values));

for i = 1:length(N_values)
    N = N_values(i);
    
    % Puntos intermedios: M = 1, 5, 10, 20, 50, 100, 200
    cid_intermedias = cid(idx_intermedias, i);
    
    % Punto aleatoria: M = N (mismo N que la columna)
    cid_aleatoria_N = cid(idx_aleatoria, i);
    
    % Concatenar M y CID, añadiendo M=N para la aleatoria
    M_total = [M_intermedias; N];
    cid_total = [cid_intermedias; cid_aleatoria_N];
    
    % Ordenar por M
    [M_total, sort_idx] = sort(M_total);
    cid_total = cid_total(sort_idx);
    
    plot(M_total, cid_total, 'o-', 'Color', colors(i,:), 'DisplayName', sprintf('N = %d', N));
end

% Punto de la red (M=0 o M=1 según convenga)
cid_red = cid(idx_red, :);
for i = 1:length(N_values)
    plot(0, cid_red(i), 's', 'Color', colors(i,:), 'HandleVisibility', 'off');
end

set(gca, 'XScale', 'log');
xticks([1, 5, 10, 20, 50, 100, 200, 500, 1000, 5000]);
xticklabels({'1','5','10','20','50','100','200','500','1000','5000'});
xlabel('M (número de subgrupos)');
ylabel('CID');
legend('Location', 'best');
title('CID vs M por número de partículas N');
grid on;
saveas(gcf, 'CID_total.png')