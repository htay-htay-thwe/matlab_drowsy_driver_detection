function J = hist_match(I, ref)
% Match histogram to reference image (channel-wise when RGB)
ref = im2double(ref);
if size(I,3)==3 && size(ref,3)==3
    J = I;
    for c=1:3, J(:,:,c) = imhistmatch(I(:,:,c), ref(:,:,c)); end
else
    if size(I,3)==3, I = rgb2gray(I); end
    if size(ref,3)==3, ref = rgb2gray(ref); end
    J = imhistmatch(I, ref);
end
end
