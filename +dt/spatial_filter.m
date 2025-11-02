function J = spatial_filter(I, kind, k, alpha)
% kind: 'mean','median','laplacian','highpass'
if nargin<3 || isempty(k), k=3; end
if nargin<4 || isempty(alpha), alpha=0.2; end

switch lower(kind)
    case 'mean'
        h = fspecial('average', k);
        J = imfilter(I, h, 'replicate');
    case 'median'
        if size(I,3)==3
            J = I; for c=1:3, J(:,:,c) = medfilt2(I(:,:,c), [k k]); end
        else
            J = medfilt2(I, [k k]);
        end
    case 'laplacian'
        h = fspecial('laplacian', alpha);
        J = I + imfilter(I, h, 'replicate'); % unsharp-like
    case 'highpass'
        h = fspecial('gaussian', k, max(1,k/6));
        low = imfilter(I,h,'replicate');
        J = imadjust(im2double(I - low) + I,[],[]);
    otherwise, error('Unknown spatial filter');
end
end
