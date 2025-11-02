function BW = segment_otsu(I)
% Otsu thresholding on grayscale; returns logical mask
if size(I,3)==3, I = rgb2gray(I); end
level = graythresh(I);
BW = imbinarize(I, level);
end
