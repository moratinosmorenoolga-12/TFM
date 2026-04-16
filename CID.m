% Cargar datos
compressed = readtable('/MATLAB Drive/TFM/tamanos_comprimidos_menos_fondo.csv', 'ReadRowNames', true);
original   = readtable('/MATLAB Drive/TFM/tamanos_originales.csv', 'ReadRowNames', true);

% N values
N_values = [200, 500, 1000, 5000];

% Tamaño original (constante para todas las imágenes)
L = original{1,1};  % 1000600

% Calcular CID = tamaño_comprimido / tamaño_original
cid = compressed{:,:} / L;
rowNames = compressed.Properties.RowNames;

%Índices
idx_aleatoria = strcmp(rowNames, 'aleatoria.tif');
idx_intermedias = contains(rowNames, 'intermedia');
idx_red=strcmp(rowNames,'red.tif');

% CID 
cid_aleatoria = cid(idx_aleatoria, :)
nombres_intermedias = rowNames(idx_intermedias);
cid_intermedias = cid(idx_intermedias, :)
cid_red=cid(idx_red,:)


% Calcular ratio CID_intermedia y red / CID_aleatoria
ratios_int = cid_intermedias ./ repmat(cid_aleatoria, sum(idx_intermedias), 1)
ratio_red=cid_red ./ cid_aleatoria

% -------------------------------------------------------
% FIGURA 1: todas las intermedias
% -------------------------------------------------------
figure;
hold on;
colors = parula(length(nombres_intermedias));

for i = 1:length(nombres_intermedias)
    label = strrep(nombres_intermedias{i}, 'intermedia_', '');
    label = strrep(label, '.tif', '');
    plot(N_values, ratios_int(i,:), 'o-', ...
        'Color', colors(i,:), ...
        'LineWidth', 1, ...
        'MarkerSize', 4, ...
        'DisplayName', label);
end

set(gca, 'XScale', 'log')
xticks(N_values); xticklabels({'200','500','1000','5000'})
xlabel('N (número de partículas)', 'FontSize', 10)
ylabel('CID_{intermedia} / CID_{aleatoria}(N)', 'FontSize', 10)
title('CID/CID aleatoria vs N para cada M subgrupo', 'FontSize', 12)
legend('Location', 'best', 'FontSize', 7)
grid on; hold off
saveas(gcf,'ratio_all.png' )

% -------------------------------------------------------
% FIGURA 2: M=050
% -------------------------------------------------------
idx_M050 = strcmp(rowNames, 'intermedia_M050.tif');
cid_M050 = cid(idx_M050, :);
ratio_M050 = cid_M050 ./ cid_aleatoria;

figure;
plot(N_values, ratio_M050, 'o-', ...
    'Color', 'r', ...
    'LineWidth', 1.2, ...
    'MarkerSize', 6, ...
    'MarkerFaceColor', 'r');
set(gca, 'XScale', 'log')
xticks(N_values); xticklabels({'200','500','1000','5000'})
xlabel('N (número de partículas)', 'FontSize', 10)
ylabel('CID_{M050} / CID_{aleatoria}', 'FontSize', 10)
title('CID_{M050}/CID_{aleatoria} vs N ', 'FontSize', 12)
grid on
saveas(gcf,'ratio_M050.png' )
% -------------------------------------------------------
% FIGURA 3: M=100
% -------------------------------------------------------
idx_M100 = strcmp(rowNames, 'intermedia_M100.tif');
cid_M100 = cid(idx_M100, :);
ratio_M100 = cid_M100 ./ cid_aleatoria;

figure;
plot(N_values, ratio_M100, 's-', ...
    'Color', [0.8 0.3 0.2], ...
    'LineWidth', 1.2, ...
    'MarkerSize', 6, ...
    'MarkerFaceColor', [0.8 0.3 0.2]);
set(gca, 'XScale', 'log')
xticks(N_values); xticklabels({'200','500','1000','5000'})
xlabel('N (número de partículas)', 'FontSize', 10)
ylabel('CID_{M100} / CID_{aleatoria}', 'FontSize', 10)
title('CID_{M100}/CID_{aleatoria} vs N', 'FontSize', 12)
grid on
saveas(gcf,'ratio_M100.png' )

% -------------------------------------------------------
% FIGURA 4: CID aleatoria vs N para las N imágenes aleatorias
% -------------------------------------------------------

figure;
plot(N_values, cid_aleatoria, 'o-', ...
    'Color', 'm' , ...
    'LineWidth', 1.2, ...
    'MarkerSize', 6, ...
    'MarkerFaceColor', 'm');
set(gca, 'XScale', 'log')
xticks(N_values); xticklabels({'200','500','1000','5000'})
xlabel('N (número de partículas)', 'FontSize', 10)
ylabel('CID_{aleatoria}', 'FontSize', 10)
title('CID_{aleatoria}', 'FontSize', 12)
grid on
saveas(gcf,'cid_aleatoria_N.png' )


% -------------------------------------------------------
% FIGURA: CID red y Ratio red — subplots juntos
% -------------------------------------------------------

figure('Name', 'RED', 'Position', [100, 100, 1000, 400]);

% Subplot izquierdo: CID red
subplot(1, 2, 1);
plot(N_values, cid_red, 'o-', ...
    'Color', [0.2 0.6 0.8], ...
    'LineWidth', 2, ...
    'MarkerSize', 8, ...
    'MarkerFaceColor', [0.2 0.6 0.8]);
set(gca, 'XScale', 'log')
annotation('arrow', ...
    [0.28 0.28], ...   % [x_inicio x_fin] en coordenadas de figura
    [0.35 0.55], ...   % [y_inicio y_fin] en coordenadas de figura
    'LineWidth', 2, ...
    'HeadWidth', 12, ...
    'HeadLength', 12, ...
    'Color', 'k');
xticks(N_values); xticklabels({'200','500','1000','5000'})
xlabel('N (número de partículas)', 'FontSize', 13)
ylabel('CID_{red}', 'FontSize', 13)
title('CID_{red}', 'FontSize', 13)
grid on

% Subplot derecho: Ratio red / aleatoria
subplot(1, 2, 2);
plot(N_values, ratio_red, 'o-', ...
    'Color', [0.2 0.6 0.8], ...
    'LineWidth', 2, ...
    'MarkerSize', 8, ...
    'MarkerFaceColor', [0.2 0.6 0.8]);
set(gca, 'XScale', 'log')
annotation('arrow', ...
    [0.82 0.82], ...   % [x_inicio x_fin]
    [0.60 0.40], ...   % [y_inicio y_fin]
    'LineWidth', 2, ...
    'HeadWidth', 12, ...
    'HeadLength', 12, ...
    'Color', 'k');
xticks(N_values); xticklabels({'200','500','1000','5000'})
xlabel('N (número de partículas)', 'FontSize', 13)
ylabel('CID_{red} / CID_{aleatoria}', 'FontSize', 13)
title('CID_{red} / CID_{aleatoria}', 'FontSize', 13)
grid on

% Título global
sgtitle('RED', 'FontSize', 15, 'FontWeight', 'bold')

print(gcf, 'cid_ratio_red.png', '-dpng', '-r300')

% -------------------------------------------------------
% FIGURA 5: Ratios CID para red y M001 vs N
% -------------------------------------------------------

% Extraer CIDs necesarios
idx_M001      = strcmp(rowNames, 'intermedia_M001.tif');
cid_M001      = cid(idx_M001, :);       % 1x4


% Calcular ratios
ratio_M001 = cid_M001 ./ cid_aleatoria;

figure;
hold on;

plot(N_values, cid_red, 'o-', ...
    'Color', [0.2 0.6 0.8], ...
    'LineWidth', 1.2, ...
    'MarkerSize', 6, ...
    'MarkerFaceColor', [0.2 0.6 0.8], ...
    'DisplayName', 'red');

plot(N_values, cid_M001, 's-', ...
    'Color', [0.9 0.4 0.2], ...
    'LineWidth', 1.2, ...
    'MarkerSize', 6, ...
    'MarkerFaceColor', [0.9 0.4 0.2], ...
    'DisplayName', 'intermedia M=1');

set(gca, 'XScale', 'log')
xticks(N_values); xticklabels({'200','500','1000','5000'})
xlabel('N (número de partículas)', 'FontSize', 10)
ylabel('CID / CID_{aleatoria}', 'FontSize', 10)
title('CID_{red} vs CID_{intermedia_M001}', 'FontSize', 12)
legend('Location', 'best', 'FontSize', 8)
saveas(gcf,'cid_red_M001.png')
grid on

% -------------------------------------------------------
% TABLA 1: CID para cada imagen y cada N
% -------------------------------------------------------

% Construir etiquetas de fila: aleatoria + intermedias + red
todas_filas = [{'aleatoria'}; ...
    cellfun(@(x) strrep(strrep(x,'intermedia_',''),'M','M='), ...
    nombres_intermedias, 'UniformOutput', false); ...
    {'red'}];

% Valores CID: aleatoria + intermedias + red
cid_todas = [cid_aleatoria; cid_intermedias; cid_red];

% Crear tabla MATLAB
T1 = array2table(cid_todas, ...
    'VariableNames', {'N_200','N_500','N_1000','N_5000'}, ...
    'RowNames', todas_filas);

fprintf('\n=== TABLA 1: CID para cada imagen y cada N ===\n')
disp(T1)

% -------------------------------------------------------
% TABLA 2: Ratios CID_intermedia / CID_aleatoria para cada N
% -------------------------------------------------------

etiq_int = cellfun(@(x) strrep(strrep(x,'intermedia_',''),'M','M='), ...
    nombres_intermedias, 'UniformOutput', false);

T2 = array2table(ratios_int, ...
    'VariableNames', {'N_200','N_500','N_1000','N_5000'}, ...
    'RowNames', etiq_int);

fprintf('\n=== TABLA 2: Ratios CID_intermedia / CID_aleatoria para cada N ===\n')
disp(T2)

% -------------------------------------------------------
% TABLA 3: CID de red e intermedia_M001 para cada N
% -------------------------------------------------------
dif_red_M001=cid_red - cid_M001;
cid_red_M001 = [cid_red; cid_M001; dif_red_M001];

T3 = array2table(cid_red_M001, ...
    'VariableNames', {'N_200','N_500','N_1000','N_5000'}, ...
    'RowNames', {'red','M=001', 'Diferencia'});

fprintf('\n=== TABLA 3: CID de red e intermedia_M001 y diferencia para cada N ===\n')
disp(T3)