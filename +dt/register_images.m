function J = register_images(I, ref)
% Optional: basic feature-based registration (if Computer Vision Toolbox available)
% Returns ref-view aligned version of I.
try
    if size(I,3)==3, Igray = rgb2gray(I); else, Igray = I; end
    if size(ref,3)==3, Rgray = rgb2gray(ref); else, Rgray = ref; end
    pts1 = detectSURFFeatures(Igray);
    pts2 = detectSURFFeatures(Rgray);
    [f1,v1] = extractFeatures(Igray, pts1);
    [f2,v2] = extractFeatures(Rgray, pts2);
    idx = matchFeatures(f1,f2,'Unique',true);
    matched1 = v1(idx(:,1)); matched2 = v2(idx(:,2));
    tform = estimateGeometricTransform2D(matched1, matched2, 'similarity');
    Rout = imref2d(size(Rgray));
    J = imwarp(I, tform, 'OutputView', Rout);
catch ME
    error(['register_images requires Computer Vision Toolbox or enough features. ', ME.message]);
end
end
