function J = hist_equalize(I)
% Histogram equalization per-channel if RGB
if size(I,3)==3
    J = I;
    for c=1:3, J(:,:,c) = histeq(I(:,:,c)); end
else
    J = histeq(I);
end
end
