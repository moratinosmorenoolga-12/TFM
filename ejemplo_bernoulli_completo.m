function ejemplo_bernoulli()
    % DEMOSTRACIÓN COMPLETA DE PROCESO DE BERNOULLI
    
    fprintf('=== ANÁLISIS DE PROCESO DE BERNOULLI ===\n\n');
    
    % 1. PARÁMETROS
    N = 1000;           % Número de ensayos
    p_valores = [0.1, 0.3, 0.5, 0.7, 0.9];  % Diferentes probabilidades
    n_replicas = 100;   % Número de secuencias a generar
    
    % 2. ANÁLISIS PARA CADA PROBABILIDAD
    figure('Position', [100, 100, 1400, 900]);
    
    for idx = 1:length(p_valores)
        p = p_valores(idx);
        
        fprintf('Probabilidad p = %.1f\n', p);
        fprintf('-------------------\n');
        
        % Teoría
        H_teorica = shannon_entropy(p);
        media_teorica = p;
        var_teorica = p * (1-p);
        
        fprintf('  Teoría:\n');
        fprintf('    Entropía:   %.4f bits\n', H_teorica);
        fprintf('    Media:      %.4f\n', media_teorica);
        fprintf('    Varianza:   %.4f\n', var_teorica);
        
        % Simulación
        H_empiricas = zeros(1, n_replicas);
        medias = zeros(1, n_replicas);
        
        for rep = 1:n_replicas
            secuencia = rand(1, N) < p;
            H_empiricas(rep) = entropia_empirica(secuencia);
            medias(rep) = mean(secuencia);
        end
        
        fprintf('  Simulación (%d réplicas):\n', n_replicas);
        fprintf('    Entropía:   %.4f ± %.4f bits\n', mean(H_empiricas), std(H_empiricas));
        fprintf('    Media:      %.4f ± %.4f\n', mean(medias), std(medias));
        fprintf('\n');
        
        % Visualización
        subplot(3, 5, idx);
        secuencia_ejemplo = rand(1, 200) < p;
        visualizar_secuencia_mini(secuencia_ejemplo, ...
            sprintf('p=%.1f', p));
        
        % Histograma de entropías
        subplot(3, 5, 5+idx);
        histogram(H_empiricas, 20, 'FaceColor', [0.3 0.6 0.9]);
        xline(H_teorica, 'r--', 'LineWidth', 2);
        xlabel('Entropía empírica');
        ylabel('Frecuencia');
        title(sprintf('Distribución H (p=%.1f)', p));
        grid on;
        
        % Histograma de medias
        subplot(3, 5, 10+idx);
        histogram(medias, 20, 'FaceColor', [0.9 0.6 0.3]);
        xline(media_teorica, 'r--', 'LineWidth', 2);
        xlabel('Media observada');
        ylabel('Frecuencia');
        title(sprintf('Distribución media (p=%.1f)', p));
        grid on;
    end
    
    %% 3. CONVERGENCIA CON TAMAÑO DE MUESTRA
    fprintf('\n=== CONVERGENCIA CON N ===\n\n');
    
    p = 0.5;  % Moneda justa
    N_valores = [10, 50, 100, 500, 1000, 5000, 10000];
    
    figure('Position', [100, 100, 800, 600]);
    
    H_teorica = shannon_entropy(p);
    H_means = zeros(size(N_valores));
    H_stds = zeros(size(N_valores));
    
    for idx = 1:length(N_valores)
        N = N_valores(idx);
        H_empiricas = zeros(1, 100);
        
        for rep = 1:100
            secuencia = rand(1, N) < p;
            H_empiricas(rep) = entropia_empirica(secuencia);
        end
        
        H_means(idx) = mean(H_empiricas);
        H_stds(idx) = std(H_empiricas);
        
        fprintf('N=%5d: H = %.4f ± %.4f\n', N, H_means(idx), H_stds(idx));
    end
    
    % Graficar convergencia
    errorbar(N_valores, H_means, H_stds, 'o-', 'LineWidth', 2, ...
             'MarkerSize', 8, 'CapSize', 10);
    hold on;
    yline(H_teorica, 'r--', 'LineWidth', 2, ...
          'Label', sprintf('H_{teórica} = %.4f', H_teorica));
    
    xlabel('Número de ensayos (N)');
    ylabel('Entropía empírica H (bits)');
    title('Convergencia de H con tamaño de muestra (p=0.5)');
    grid on;
    set(gca, 'XScale', 'log');
    legend('H empírica ± std', 'H teórica', 'Location', 'best');
    
    %% 4. LEY DE LOS GRANDES NÚMEROS
    fprintf('\n=== LEY DE LOS GRANDES NÚMEROS ===\n\n');
    
    p = 0.7;
    N_max = 10000;
    
    secuencia = rand(1, N_max) < p;
    medias_acumuladas = cumsum(secuencia) ./ (1:N_max);
    
    figure('Position', [100, 100, 800, 500]);
    
    plot(1:N_max, medias_acumuladas, 'b-', 'LineWidth', 1.5);
    hold on;
    yline(p, 'r--', 'LineWidth', 2, 'Label', sprintf('p = %.1f', p));
    
    xlabel('Número de ensayos');
    ylabel('Proporción acumulada de éxitos');
    title('Ley de los Grandes Números para Bernoulli(0.7)');
    grid on;
    ylim([0.5, 0.9]);
    
    fprintf('Primera vez que se acerca a p±0.01:\n');
    idx_converge = find(abs(medias_acumuladas - p) < 0.01, 1);
    fprintf('  N = %d ensayos\n', idx_converge);
    
    fprintf('\n=== FIN DEL ANÁLISIS ===\n');
end

function H_emp = entropia_empirica(secuencia)
    n_caras = sum(secuencia);
    n_total = length(secuencia);
    p_cara = n_caras / n_total;
    
    if p_cara == 0 || p_cara == 1
        H_emp = 0;
    else
        H_emp = -p_cara * log2(p_cara) - (1-p_cara) * log2(1-p_cara);
    end
end

function H = shannon_entropy(p)
    if p == 0 || p == 1
        H = 0;
    else
        H = -p * log2(p) - (1-p) * log2(1-p);
    end
end

function visualizar_secuencia_mini(secuencia, titulo)
    N = length(secuencia);
    matriz = reshape(secuencia(1:min(N,200)), [], 20);
    
    imagesc(matriz);
    colormap([1 1 1; 0 0 1]);
    title(titulo);
    axis off;
end

% Moneda justa = Bernoulli(0.5)
moneda_justa = rand(1, 100) < 0.5;

% Moneda sesgada a cara = Bernoulli(0.7)
moneda_sesgada_cara = rand(1, 100) < 0.7;

% Moneda muy sesgada a cruz = Bernoulli(0.1)
moneda_sesgada_cruz = rand(1, 100) < 0.1;

% Moneda trucada (siempre cara) = Bernoulli(1.0)
moneda_trucada = ones(1, 100);