function moneda_entropy_analysis()
    
    % 1. CÁLCULO TEÓRICO DE ENTROPÍA = SHANNON ENTROPY

    
    % Definir rango de probabilidades
    p_range = 0.01:0.01:0.99;
    H_teorica = zeros(size(p_range));
    
    % Calcular entropía de Shannon para cada probabilidad
    for i = 1:length(p_range)
        p = p_range(i);
        H_teorica(i) = shannon_entropy(p);
    end
    
    % Graficar entropía teórica
    figure('Position', [100, 100, 700, 400]);
    
    plot(p_range, H_teorica, 'b-', 'LineWidth', 2);
    xlabel('Probabilidad de Cara (p)');
    ylabel('Entropía H (bits)');
    title('Entropía de Shannon Teórica');
    grid on;
    hold on;
    plot(0.5, 1, 'ro', 'MarkerSize', 10, 'LineWidth', 2);
    text(0.5, 0.75, 'Máxima incertidumbre', 'HorizontalAlignment', 'center');
    saveas(gcf,'entropia_shannon.png' )
    
    % 2. SIMULACIÓN Y COMPRESIÓN
    
    % Parámetros de simulación
    N_lanzamientos = [100, 500, 1000, 5000, 10000]; 
    p_valores = [0.1, 0.3, 0.5, 0.7, 0.9]; % Diferentes probabilidades
    
    % Almacenar resultados
    resultados = struct();
    
    for idx_p = 1:length(p_valores)
        p = p_valores(idx_p);
        H_empirica = zeros(size(N_lanzamientos));
        
        fprintf('\n  Probabilidad p = %.2f (H teórica = %.4f bits)\n', ...
                p, shannon_entropy(p));
        
        for idx_n = 1:length(N_lanzamientos)
            N = N_lanzamientos(idx_n);
            
            % Generar secuencia de lanzamientos
            % 1 = Cara, 0 = Cruz
            secuencia = rand(1, N) < p;
            
            % Calcular entropía empírica
            H_empirica(idx_n) = entropia_empirica(secuencia);
            

            
            fprintf('    N=%5d: H_emp=%.4f\n', N, H_empirica(idx_n));
        end
        
        % Guardar resultados
        resultados(idx_p).p = p;
        resultados(idx_p).H_teorica = shannon_entropy(p);
        resultados(idx_p).H_empirica = H_empirica;

    end
    
    % 3. COMPARACIÓN: ENTROPÍA TEÓRICA VS EMPÍRICA
    figure('Position', [100, 100, 700, 400]);
    hold on;
    colores = lines(length(p_valores));
    
    for idx_p = 1:length(p_valores)
        plot(N_lanzamientos, resultados(idx_p).H_empirica, ...
             'o-', 'Color', colores(idx_p,:), 'LineWidth', 1.5, ...
             'DisplayName', sprintf('p=%.1f (H_{teo}=%.3f)', ...
                                   p_valores(idx_p), ...
                                   resultados(idx_p).H_teorica));
        
        % Línea horizontal con valor teórico
        yline(resultados(idx_p).H_teorica, '--', 'Color', colores(idx_p,:), 'LineWidth', 1, 'HandleVisibility', 'off');
    end
    
    xlabel('Número de Lanzamientos (N)');
    ylabel('Entropía Empírica (bits)');
    title('Convergencia a Entropía Teórica');
    legend('Location', 'best');
    grid on;
    set(gca, 'XScale', 'log');
    saveas(gcf,'convergencia.png' )
   
    %% 5. CASOS ESPECIALES
    
    N_test = 10000;
    
    % Caso 1: Moneda justa (máxima entropía)
    fprintf('\n  a) Moneda justa (p=0.5):\n');
    sec_justa = rand(1, N_test) < 0.5;
    analizar_secuencia(sec_justa, 0.5, '     ');
    
    % Caso 2: Moneda sesgada (p=0.9)
    fprintf('\n  b) Moneda muy sesgada (p=0.9):\n');
    sec_sesgada = rand(1, N_test) < 0.9;
    analizar_secuencia(sec_sesgada, 0.9, '     ');
    
    % Caso 3: Moneda perfecta (siempre cara)
    fprintf('\n  c) Moneda determinista (p=1.0):\n');
    sec_determinista = ones(1, N_test);
    analizar_secuencia(sec_determinista, 1.0, '     ');
  
    

% FUNCIONES AUXILIARES

function H = shannon_entropy(p)
    % Calcula la entropía de Shannon para distribución binomial
    % H(X) = -p*log2(p) - (1-p)*log2(1-p)
    
    if p == 0 || p == 1    % P=1 siempre cara, p=0 siempre cruz
        H = 0;
    else
        H = -p * log2(p) - (1-p) * log2(1-p);
    end
end

function H_emp = entropia_empirica(secuencia)
    % Calcula entropía empírica basada en frecuencias observadas
    
    n_caras = sum(secuencia);
    n_total = length(secuencia);
    
    p_cara = n_caras / n_total;
    p_cruz = 1 - p_cara;
    
    if p_cara == 0 || p_cara == 1
        H_emp = 0;
    else
        H_emp = -p_cara * log2(p_cara) - p_cruz * log2(p_cruz);
    end
end

function analizar_secuencia(secuencia, p_teorica, prefijo)
    % Analiza y muestra estadísticas de una secuencia
    
    H_teorica = shannon_entropy(p_teorica);
    H_empirica = entropia_empirica(secuencia);
   
    
    n_caras = sum(secuencia);
    n_total = length(secuencia);
    p_observada = n_caras / n_total;
    
    fprintf('%sH teórica:     %.4f bits\n', prefijo, H_teorica);
    fprintf('%sH empírica:    %.4f bits\n', prefijo, H_empirica);
    fprintf('%sp observada:   %.4f (esperada: %.4f)\n', prefijo, p_observada, p_teorica);
  
end

function visualizar_secuencia(secuencia, titulo_txt)
    % Visualiza una secuencia binaria como una imagen tipo código de barras
    
    imagesc(secuencia);
    colormap(gray);
    title(titulo_txt);
    xlabel('Índice');
    yticks([]); % quitar eje vertical
end
end