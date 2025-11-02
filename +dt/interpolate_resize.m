function J = interpolate_resize(I, scale_or_size, method)
% If scale_or_size is scalar -> scale, else [h w] target size
if nargin<3 || isempty(method), method='bicubic'; end
if isscalar(scale_or_size)
    J = imresize(I, scale_or_size, method);
else
    J = imresize(I, scale_or_size, method);
end
J = im2double(J);
end
