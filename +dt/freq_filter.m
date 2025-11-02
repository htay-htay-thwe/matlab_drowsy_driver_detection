function J = freq_filter(I, type, param)
% Ideal frequency filters: 'lp','hp','bp'
% param: lp/hp -> cutoff radius (pixels)
%        bp    -> [center width]
if size(I,3)==3
    J = zeros(size(I));
    for c=1:3, J(:,:,c) = f1(I(:,:,c), type, param); end
else
    J = f1(I, type, param);
end

function out = f1(im, type, param)
im = im2double(im);
[m,n] = size(im);
F = fftshift(fft2(im));
[u,v] = meshgrid((-floor(n/2)):(ceil(n/2)-1), (-floor(m/2)):(ceil(m/2)-1));
D = sqrt(u.^2 + v.^2);
switch lower(type)
    case 'lp'
        D0 = param;
        H = double(D <= D0);
    case 'hp'
        D0 = param;
        H = double(D > D0);
    case 'bp'
        D0 = param(1); W = param(2);
        H = double( (D >= (D0 - W/2)) & (D <= (D0 + W/2)) );
    otherwise
        error('Unknown frequency filter type');
end
G = F .* H;
out = real(ifft2(ifftshift(G)));
out = mat2gray(out);
end
end
