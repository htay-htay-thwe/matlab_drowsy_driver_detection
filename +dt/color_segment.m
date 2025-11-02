function BW = color_segment(I, Hrange, Srange, Vrange)
% Segment in HSV with ranges [min max] each in 0..1
if size(I,3)~=3, error('Color segmentation requires RGB'); end
HSV = rgb2hsv(I);
H = HSV(:,:,1); S = HSV(:,:,2); V = HSV(:,:,3);
BW = (H>=Hrange(1) & H<=Hrange(2)) & (S>=Srange(1) & S<=Srange(2)) & (V>=Vrange(1) & V<=Vrange(2));
BW = im2double(BW);
end
