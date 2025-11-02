function BW = region_grow(I, seed, tol)
% Region growing using fast marching (imsegfmm) on intensity distance
% I: image (RGB or gray), seed: [row col], tol in 0..1 (larger -> larger region)
if size(I,3)==3, G = rgb2gray(I); else, G = I; end
G = im2double(G);
seed = round(seed);
seed(1) = max(1,min(size(G,1),seed(1)));
seed(2) = max(1,min(size(G,2),seed(2)));
sval = G(seed(1),seed(2));
W = 1 - mat2gray(abs(G - sval)); % high where close to seed intensity
L = imsegfmm(W, seed(1), seed(2), 1 - tol); % greater than zero are in the basin
BW = L > 0;
end
