clear all;
img = imread('moleculas_bw.png');
function v = raster_scan(img)
    v = img(:);   % MATLAB ya usa column-major, pero esto linealiza
end
print('v')
