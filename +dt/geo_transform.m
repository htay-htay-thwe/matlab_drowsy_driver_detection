function J = geo_transform(I, kind, varargin)
% kind: 'translate','scale','rotate','affine'
p = inputParser;
addParameter(p,'Param',[]);
addParameter(p,'Interp','bilinear'); % nearest, bilinear, bicubic
parse(p, varargin{:});
P = p.Results.Param;
interp = lower(p.Results.Interp);

switch lower(kind)
    case 'translate'
        if numel(P)~=2, error('Translate Param must be [tx ty]'); end
        J = imtranslate(I, [P(2) P(1)], interp, 'FillValues', 0);
    case 'scale'
        if isscalar(P), s = [P P]; else, s = P; end
        J = imresize(I, s, interp);
    case 'rotate'
        J = imrotate(I, P, interp, 'crop');
    case 'affine'
        M = P;
        if all(size(M)==[2 3])
            A = affine2d([M; 0 0 1]);
        elseif all(size(M)==[3 3])
            A = affine2d(M);
        else
            error('Affine Param must be 2x3 or 3x3 matrix');
        end
        Ra = imref2d(size(I(:,:,1)));
        J = imwarp(I, A, interp, 'OutputView', Ra);
    otherwise
        error('Unknown geo transform');
end
J = im2double(J);
end
