function J = radial_distortion_correct(I, k)
% Simple radial distortion correction without camera params.
% k < 0 -> barrel correction, k > 0 -> pincushion correction
% Uses inverse mapping + bilinear interpolation.
I = im2double(I);
[h,w,~] = size(I);
[xx,yy] = meshgrid(1:w,1:h);
xc = (w+1)/2; yc = (h+1)/2;
x = (xx - xc) / xc; y = (yy - yc) / yc;
r2 = x.^2 + y.^2;
xd = x .* (1 + k*r2);
yd = y .* (1 + k*r2);
xi = x; yi = y;
for it=1:3
    rp2 = xi.^2 + yi.^2;
    fx = xi .* (1 + k*rp2) - x;
    fy = yi .* (1 + k*rp2) - y;
    dfdxi = 1 + 3*k*xi.^2 + k*yi.^2;
    dfdyi = 1 + k*xi.^2 + 3*k*yi.^2;
    xi = xi - fx ./ max(dfdxi,1e-6);
    yi = yi - fy ./ max(dfdyi,1e-6);
end
XI = xi*xc + xc; YI = yi*yc + yc;
if size(I,3)==3
    J = zeros(size(I));
    for c=1:3
        J(:,:,c) = interp2(xx,yy,I(:,:,c), XI, YI, 'linear', 0);
    end
else
    J = interp2(xx,yy,I, XI, YI, 'linear', 0);
end
J = im2double(J);
end
