function J = morph_ops(I, op, r)
% Morphology on binary or grayscale images. r is disk radius.
% This version inlines Otsu binarization (no call to segment_otsu).

if nargin < 3, r = 3; end
se = strel('disk', r, 0);

% --- Make a binary mask (inline Otsu) ---
if islogical(I)
    Ibin = I;
else
    if size(I,3) == 3, G = rgb2gray(I); else, G = I; end
    G = im2double(G);
    level = graythresh(G);
    Ibin = imbinarize(G, level);
end

% --- Apply the chosen morphological op ---
switch lower(op)
    case 'dilate', J = imdilate(Ibin, se);
    case 'erode',  J = imerode(Ibin, se);
    case 'open',   J = imopen(Ibin, se);
    case 'close',  J = imclose(Ibin, se);
    case 'shape',  J = imclose(imopen(Ibin, se), se); % open then close
    otherwise, error('Unknown morphology op');
end

J = im2double(J);
end
