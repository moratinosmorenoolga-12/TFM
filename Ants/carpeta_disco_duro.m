%% DIAGNÓSTICO DE CARPETA — ejecutar ANTES que cid_hormigas.m
% Solo lista lo que hay en el disco. No procesa nada.
clear all; clc;

carpeta = 'D:/Dense Ants in 4.5 cm cell/20.07.09 0.36g';

%% 1. ¿Existe la carpeta?
fprintf('=== PASO 1: Verificar carpeta ===\n');
if isfolder(carpeta)
    fprintf('  OK — Carpeta encontrada: %s\n\n', carpeta);
else
    fprintf('  ERROR — Carpeta NO encontrada: %s\n', carpeta);
    fprintf('  Prueba con estas variantes:\n');
    letras = 'CDEFGHIJ';
    for k = 1:length(letras)
        ruta_alt = strrep(carpeta, 'D:', [letras(k) ':']);
        if isfolder(ruta_alt)
            fprintf('    ENCONTRADA en: %s\n', ruta_alt);
        end
    end
    fprintf('\n  Si no aparece ninguna, ejecuta esto en MATLAB:\n');
    fprintf('    ls D:/\n');
    return;
end

%% 2. Listar TODOS los archivos (cualquier extensión)
fprintf('=== PASO 2: Todos los archivos en la carpeta ===\n');
todos = dir(carpeta);
n_total = 0;
for k = 1:length(todos)
    if ~todos(k).isdir
        n_total = n_total + 1;
        if n_total <= 10   % mostrar solo los primeros 10
            fprintf('  [%d] nombre="%s"  tamaño=%d bytes\n', ...
                n_total, todos(k).name, todos(k).bytes);
        end
    end
end
fprintf('  ... Total archivos (no carpetas): %d\n\n', n_total);

%% 3. Listar por extensión
fprintf('=== PASO 3: Archivos por extensión ===\n');
extensiones = {'.jpg', '.JPG', '.jpeg', '.JPEG', '.png', '.PNG', '.tif', '.tiff'};
for e = 1:length(extensiones)
    lista = dir(fullfile(carpeta, ['*' extensiones{e}]));
    if ~isempty(lista)
        fprintf('  %s : %d archivos\n', extensiones{e}, length(lista));
        fprintf('    Primero : %s\n', lista(1).name);
        fprintf('    Último  : %s\n', lista(end).name);
    end
end
fprintf('\n');

%% 4. Nombre exacto del primer archivo imagen
fprintf('=== PASO 4: Nombre exacto del primer archivo ===\n');
for e = 1:length(extensiones)
    lista = dir(fullfile(carpeta, ['*' extensiones{e}]));
    if ~isempty(lista)
        nombre = lista(1).name;
        fprintf('  Nombre completo : "%s"\n', nombre);
        fprintf('  Longitud        : %d caracteres\n', length(nombre));
        fprintf('  Bytes ASCII     : ');
        fprintf('%d ', double(nombre));
        fprintf('\n');
        break;
    end
end

%% 5. Probar acceso directo al primer frame
fprintf('\n=== PASO 5: Probar acceso directo ===\n');
candidatos = {
    'Image_0001.jpg',  'Image_0001.JPG',  'Image_00001.jpg', ...
    'image_0001.jpg',  'IMAGE_0001.JPG',  'Image_0001.jpeg', ...
    'Image_1.jpg',     'img_0001.jpg',    'frame_0001.jpg'
};
encontrado = false;
for k = 1:length(candidatos)
    ruta = fullfile(carpeta, candidatos{k});
    if isfile(ruta)
        fprintf('  ENCONTRADO: "%s"\n', candidatos{k});
        encontrado = true;
    end
end
if ~encontrado
    fprintf('  Ningún candidato estándar funciona.\n');
    fprintf('  El nombre real es el que aparece en PASO 4.\n');
end

fprintf('\n=== FIN DIAGNÓSTICO ===\n');
fprintf('Copia y pega el resultado completo para ajustar cid_hormigas.m\n');
