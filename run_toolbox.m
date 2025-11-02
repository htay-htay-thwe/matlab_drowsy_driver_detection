function run_toolbox
% Drowsy Driver Detection – Image Processing Toolbox GUI (MATLAB Online compatible)
% Requirements: Image Processing Toolbox (core).
% Optional: We include a drowsiness detector that DOES NOT require CV Toolbox.

S.img = [];
S.result = [];

uf = uifigure('Name','Drowsy Driver Detection Toolbox','Position',[50 50 1200 650]);

pLeft  = uipanel(uf,'Title','Controls','Position',[10 10 360 630]);
pRight = uipanel(uf,'Title','Preview','Position',[380 10 810 630]);

ax1 = uiaxes(pRight,'Position',[20 340 370 260]); title(ax1,'Original');
ax2 = uiaxes(pRight,'Position',[420 340 370 260]); title(ax2,'Result');
ax3 = uiaxes(pRight,'Position',[220 40 370 260]); title(ax3,'Histogram / Spectrum');

uibutton(pLeft,'Text','Load Image','Position',[20 580 140 28],...
    'ButtonPushedFcn',@(btn,~)onLoad());
uibutton(pLeft,'Text','Save Result','Position',[180 580 140 28],...
    'ButtonPushedFcn',@(btn,~)onSave());

uilabel(pLeft,'Text','Module','Position',[20 540 80 22]);
ddMod = uidropdown(pLeft,'Items',{'Histogram','Spatial Filtering','Frequency Filtering',...
    'Edge Detection','Segmentation','Morphology','Geometry/Interpolation','Drowsiness'},...
    'Position',[120 540 200 22], 'Value','Histogram', 'ValueChangedFcn',@(dd,~)refreshOps());

uilabel(pLeft,'Text','Operation','Position',[20 508 80 22]);
ddOp = uidropdown(pLeft,'Items',{},'Position',[120 508 200 22]);

uilabel(pLeft,'Text','Param 1','Position',[20 470 80 22]);
edP1 = uieditfield(pLeft,'text','Position',[120 470 200 22],'Value','');

uilabel(pLeft,'Text','Param 2','Position',[20 438 80 22]);
edP2 = uieditfield(pLeft,'text','Position',[120 438 200 22],'Value','');

uilabel(pLeft,'Text','Param 3','Position',[20 406 80 22]);
edP3 = uieditfield(pLeft,'text','Position',[120 406 200 22],'Value','');

cbGray = uicheckbox(pLeft,'Text','Force grayscale processing','Position',[20 372 200 22],'Value',false);
cbShowHist = uicheckbox(pLeft,'Text','Show histogram / spectrum','Position',[20 346 200 22],'Value',true);

uibutton(pLeft,'Text','Apply','Position',[20 300 140 32], 'ButtonPushedFcn',@(btn,~)onApply());
uibutton(pLeft,'Text','Reset','Position',[180 300 140 32], 'ButtonPushedFcn',@(btn,~)onReset());

uitextarea(pLeft,'Editable','off','Position',[20 20 320 260],...
    'Value', { ...
    'How to use:',...
    '1) Load an image (for image ops).',...
    '2) Choose Module + Operation.',...
    '3) Set Parameters (if required).',...
    '4) Click Apply.',...
    '',...
    'Examples:',...
    'Histogram Matching: Param1=reference image path',...
    'Mean/Median: Param1=kernel size (odd)',...
    'Laplacian/High-pass: Param1=alpha(0..1)',...
    'Freq LP/HP/BP: Param1=cutoff(px), Param2=width (BP)',...
    'Canny: Param1=[low high] thresholds (0..1)',...
    'Region grow: Param1=[row col], Param2=tol (0..1)',...
    'HSV seg: P1=[Hmin Hmax], P2=[Smin Smax], P3=[Vmin Vmax]',...
    'Morph: P2=radius (pixels)',...
    'Translate: P1=[ty tx]',...
    'Scale: P1=[sx sy] or scalar, P2=interp',...
    'Rotate: P1=angle(deg), P2=interp',...
    'Affine: P1=2x3 or 3x3 matrix (row-wise)',...
    'Radial Corr: P1=k (neg=barrel, pos=pinc.)',...
    'Resize: P1=[h w] or scalar, P2=interp',...
    'Drowsiness: P1=video path (or blank to browse), P2=eyeThresh, P3=perclosThresh'});

refreshOps();

    function onLoad()
        [f,p] = uigetfile({'*.jpg;*.png;*.bmp;*.tif','Images'},'Select image');
        if isequal(f,0), return; end
        S.img = im2double(imread(fullfile(p,f)));
        show();
    end

    function onSave()
        if isempty(S.result), uialert(uf,'No result to save.','Info'); return; end
        [f,p] = uiputfile({'*.png';'*.jpg'},'Save result as');
        if isequal(f,0), return; end
        imwrite(S.result, fullfile(p,f));
    end

    function refreshOps()
        switch ddMod.Value
            case 'Histogram', ddOp.Items = {'Equalization','Matching','Brightness/Contrast (gamma)'};
            case 'Spatial Filtering', ddOp.Items = {'Mean','Median','Laplacian','High-pass'};
            case 'Frequency Filtering', ddOp.Items = {'Low-pass (ideal)','High-pass (ideal)','Band-pass (ideal)'};
            case 'Edge Detection', ddOp.Items = {'Sobel','Prewitt','Canny'};
            case 'Segmentation', ddOp.Items = {'Otsu Threshold','Region Growing','Color Seg (HSV)'};
            case 'Morphology', ddOp.Items = {'Dilate','Erode','Open','Close','Shape-based (Open->Close)'};
            case 'Geometry/Interpolation', ddOp.Items = {'Translate','Scale','Rotate','Affine','Radial Distortion Corr','Resize'};
            case 'Drowsiness', ddOp.Items = {'PERCLOS (Video, no CVT)'};
        end
        ddOp.Value = ddOp.Items{1};
    end

    function onApply()
        % For image-based modules, require an image
        m = ddMod.Value; o = ddOp.Value;
        p1 = strtrim(edP1.Value); p2 = strtrim(edP2.Value); p3 = strtrim(edP3.Value);

        try
            switch m
                case 'Histogram'
                    requireImage();
                    Iin = maybeGray(S.img);
                    switch o
                        case 'Equalization', S.result = dt.hist_equalize(Iin);
                        case 'Matching'
                            if isempty(p1), error('Param1: reference image path required.'); end
                            S.result = dt.hist_match(Iin, im2double(imread(p1)));
                        case 'Brightness/Contrast (gamma)'
                            alpha = valOr(p1,1.0); beta = valOr(p2,0.0); gamma = valOr(p3,1.0);
                            S.result = dt.adjust_intensity(Iin,alpha,beta,gamma);
                    end

                case 'Spatial Filtering'
                    requireImage();
                    Iin = maybeGray(S.img);
                    switch o
                        case 'Mean',    S.result = dt.spatial_filter(Iin,'mean', oddOr(valOr(p1,3)));
                        case 'Median',  S.result = dt.spatial_filter(Iin,'median', oddOr(valOr(p1,3)));
                        case 'Laplacian', S.result = dt.spatial_filter(Iin,'laplacian', [], clamp01(valOr(p1,0.2)));
                        case 'High-pass', S.result = dt.spatial_filter(Iin,'highpass', oddOr(valOr(p1,7)), clamp01(valOr(p2,0.2)));
                    end

                case 'Frequency Filtering'
                    requireImage();
                    Iin = maybeGray(S.img);
                    cutoff = max(1, round(valOr(p1,30)));
                    switch o
                        case 'Low-pass (ideal)',  S.result = dt.freq_filter(Iin,'lp',cutoff);
                        case 'High-pass (ideal)', S.result = dt.freq_filter(Iin,'hp',cutoff);
                        case 'Band-pass (ideal)'
                            width = max(1, round(valOr(p2,15)));
                            S.result = dt.freq_filter(Iin,'bp',[cutoff width]);
                    end

                case 'Edge Detection'
                    requireImage();
                    Iin = maybeGray(S.img);
                    switch o
                        case 'Sobel',   S.result = dt.edge_detect(Iin,'sobel');
                        case 'Prewitt', S.result = dt.edge_detect(Iin,'prewitt');
                        case 'Canny'
                            if isempty(p1), S.result = dt.edge_detect(Iin,'canny');
                            else
                                t = str2num(p1); %#ok<ST2NM>
                                if numel(t)==2, S.result = dt.edge_detect(Iin,'canny',t); else, S.result = dt.edge_detect(Iin,'canny'); end
                            end
                    end

                case 'Segmentation'
                    requireImage();
                    Iin = maybeGray(S.img);
                    switch o
                        case 'Otsu Threshold', S.result = dt.segment_otsu(Iin);
                        case 'Region Growing'
                            if isempty(p1), error('Param1: seed [row col] required, e.g. [100 150]'); end
                            seed = str2num(p1); tol = clamp01(valOr(p2,0.05));
                            S.result = dt.region_grow(Iin, seed, tol);
                        case 'Color Seg (HSV)'
                            H = parse2(p1, [0 1]); Sx = parse2(p2, [0 1]); V = parse2(p3, [0 1]);
                            S.result = dt.color_segment(S.img, H, Sx, V);
                    end

                case 'Morphology'
                    requireImage();
                    Iin = maybeGray(S.img);
                    switch o
                        case {'Dilate','Erode','Open','Close'}
                            r = max(1,round(valOr(p2,3))); op = lower(o);
                            S.result = dt.morph_ops(Iin, op, r);
                        case 'Shape-based (Open->Close)', S.result = dt.morph_ops(Iin, 'shape', 3);
                    end

                case 'Geometry/Interpolation'
                    requireImage();
                    Iin = maybeGray(S.img);
                    switch o
                        case 'Translate'
                            if isempty(p1), error('Param1: [ty tx] required'); end
                            t = str2num(p1);
                            S.result = dt.geo_transform(Iin,'translate','Param',t);
                        case 'Scale'
                            s = valOrVec(p1,[1.5 1.5]); interp = strOr(p2,'bilinear');
                            S.result = dt.geo_transform(Iin,'scale','Param',s,'Interp',interp);
                        case 'Rotate'
                            ang = valOr(p1,30); interp = strOr(p2,'bilinear');
                            S.result = dt.geo_transform(Iin,'rotate','Param',ang,'Interp',interp);
                        case 'Affine'
                            if isempty(p1), error('Param1: 2x3 or 3x3 affine matrix required'); end
                            M = reshape(str2num(p1),[],3); %#ok<ST2NM>
                            S.result = dt.geo_transform(Iin,'affine','Param',M);
                        case 'Radial Distortion Corr'
                            k = valOr(p1,-0.2);
                            S.result = dt.radial_distortion_correct(Iin,k);
                        case 'Resize'
                            sc = valOrVec(p1,0.5); interp = strOr(p2,'bicubic');
                            S.result = dt.interpolate_resize(Iin, sc, interp);
                    end

                case 'Drowsiness'
                    % PERCLOS on video (no CV Toolbox needed)
                    vid = p1;
                    if isempty(vid)
                        [f,p] = uigetfile({'*.mp4;*.avi;*.mov','Video'}, 'Select video');
                        if isequal(f,0), return; end
                        vid = fullfile(p,f);
                    end
                    eyeT  = valOr(p2, 0.18);
                    percT = valOr(p3, 0.40);
                    opts = struct('eyeThresh',eyeT,'perclosThresh',percT,'sampleStride',2,'minBurstSec',2.0,'roi',[]);
                    R = dt.drowsy_perclos_nocv(vid, opts);
                    uialert(uf, sprintf('%s — %s', tern(R.drowsy,'DROWSY','ALERT'), R.reason), 'Drowsiness');
                    S.result = [];  % result shown in separate plot/popup
            end

            show();

            % Histogram panel (only for image ops)
            if ~strcmp(m,'Drowsiness') && cbShowHist.Value
                if ~isempty(S.result)
                    if size(S.result,3)==3
                        imhist(ax3, rgb2gray(S.result), 256); title(ax3,'Histogram (gray)');
                    else
                        imhist(ax3, S.result, 256); title(ax3,'Histogram');
                    end
                end
            else
                cla(ax3); title(ax3,'');
            end

        catch ME
            uialert(uf, ME.message, 'Error');
        end
    end

    function onReset()
        S.result = []; show(); cla(ax3); title(ax3,'');
        edP1.Value=''; edP2.Value=''; edP3.Value='';
    end

    function show()
        if ~isempty(S.img), imshow(S.img, 'Parent',ax1, 'Border','tight'); else, cla(ax1); title(ax1,'Original'); end
        if ~isempty(S.result), imshow(S.result, 'Parent',ax2, 'Border','tight'); else, cla(ax2); title(ax2,'Result'); end
    end

    % ------- helpers -------
    function requireImage()
        if isempty(S.img)
            uialert(uf,'Please load an image first (Load Image).','No Image'); error('no image');
        end
    end
    function J = maybeGray(I)
        if cbGray.Value && size(I,3)==3, J = rgb2gray(I); else, J = I; end
    end
    function v = valOr(s,def), if isempty(s), v = def; else, v = str2double(s); if isnan(v), v = def; end, end, end
    function v = valOrVec(s,def), if isempty(s), v = def; else, v = str2num(s); if isempty(v), v = def; end, end, end %#ok<ST2NM>
    function v = strOr(s,def), if isempty(s), v = def; else, v = s; end, end
    function k = oddOr(k), if mod(k,2)==0, k=k+1; end, end
    function x = clamp01(x), x = max(0,min(1,x)); end
    function vv = parse2(s,def), if isempty(s), vv = def; else, vv = str2num(s); if numel(vv)~=2, vv=def; end, end, end %#ok<ST2NM>
    function t = tern(c,a,b), if c, t=a; else, t=b; end, end
end
