% Entropía de Shannon para una moneda sesgada (Bernoulli)

p = linspace(0,1,500);          % Probabilidades de cara
H = -p .* log2(p) - (1-p).*log2(1-p);

% Manejar los casos p=0 o p=1 (0*log(0) debe ser 0)
H(p==0 | p==1) = 0;

figure;
plot(p, H, 'LineWidth', 2);
xlabel('p (probabilidad de cara)');
ylabel('H(p) [bits]');
title('Entropía de Shannon para un proceso de Bernoulli');
grid on;

% Mostrar el valor en p=0.5
hold on;
plot(0.5, 1, 'ro', 'MarkerSize', 8, 'MarkerFaceColor', 'r');
text(0.4, 0.9, 'H(0.5)=1 bit');
