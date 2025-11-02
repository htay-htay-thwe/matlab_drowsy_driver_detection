function J = edge_detect(I, method, thresh)
% method: 'sobel','prewitt','canny'; thresh optional for canny [low high]
if size(I,3)==3, I = rgb2gray(I); end
switch lower(method)
    case 'sobel',   J = edge(I,'sobel');
    case 'prewitt', J = edge(I,'prewitt');
    case 'canny'
        if nargin>=3 && ~isempty(thresh), J = edge(I,'canny',thresh);
        else, J = edge(I,'canny');
        end
    otherwise, error('Unknown edge method');
end
J = im2double(J);
end
