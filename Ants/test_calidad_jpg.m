img = imread('D:/Dense Ants in 4.5 cm cell/20.07.09 0.36g/Image_0001.jpg');
img_d = double(img);

figure;
subplot(2,1,1);
% Zona exterior gris (esquina superior izquierda, fuera de la placa)
plot(img_d(50, 10:60), 'b-o', 'MarkerSize', 4);
title('Perfil en zona exterior (fondo gris)');
xlabel('Posicion del pixel'); ylabel('Valor de brillo');
grid on;

subplot(2,1,2);
% Zoom para ver si hay oscilaciones de periodo 8
plot(img_d(50, 10:60), 'b-o', 'MarkerSize', 4);
% Marcar las fronteras de bloques 8x8
hold on;
for b = 1:8:50
    xline(b, 'r--', 'Alpha', 0.5);
end
title('Mismo perfil con fronteras de bloques JPEG (lineas rojas cada 8px)');
xlabel('Posicion del pixel'); ylabel('Valor de brillo');
grid on;

%Lo que confirma la buena calidad: los saltos del perfil 
% no coinciden con las líneas rojas (fronteras de bloques cada 8px). 
% Si hubiera artefactos JPEG verías valles o picos justo en las posiciones 9, 17, 25, 33, 41, 49. 
% Mirando la gráfica, los saltos ocurren en posiciones aleatorias sin ninguna relación 
% con las líneas rojas.