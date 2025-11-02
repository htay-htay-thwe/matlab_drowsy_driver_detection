function R = drowsy_perclos_nocv(videoFile, opts)
% R = dt.drowsy_perclos_nocv(videoFile, opts)
% PERCLOS-based drowsiness detector WITHOUT Computer Vision Toolbox.
% Key ideas:
%   - Works on a fixed upper-central ROI (where eyes usually are)
%   - Uses motion and local-contrast weighting (frame differencing + high-pass)
%   - Auto-calibrates the "closed-eye" threshold from the first ~2 seconds
%
% opts (all optional):
%   .sampleStride   (default 2)   process every Nth frame
%   .minBurstSec    (default 2.0) continuous closed seconds => drowsy
%   .perclosThresh  (default 0.40)
%   .roi            ([])          manual [x y w h] eye ROI (pixels). If empty, auto upper-center.
%   .initSec        (default 2)   seconds to learn adaptive threshold
%   .alphaSmooth    (default 0.25)EWMA smoothing of the score (0..1)
%
% Output:
%   R.fps, R.idx, R.score, R.closed, R.perclos, R.drowsy, R.reason

if nargin < 2, opts = struct(); end
opts = def(opts,'sampleStride',2);
opts = def(opts,'minBurstSec',2.0);
opts = def(opts,'perclosThresh',0.40);
opts = def(opts,'roi',[]);
opts = def(opts,'initSec',2);
opts = def(opts,'alphaSmooth',0.25);

vr  = VideoReader(videoFile);
fps = vr.FrameRate;
st  = max(1, round(opts.sampleStride));
initFrames = max(10, round(opts.initSec * fps / st));

scores  = [];  % eye-open score (higher = more open)
closed  = [];  % boolean per frame
idx     = [];  % frame indices processed

prevG   = [];  % previous grayscale (for motion)
fno = 0;
ewma = [];     % smoothed score
thr = [];      % adaptive closed-eye threshold (computed from early frames)

while hasFrame(vr)
    fno = fno + 1;
    F = im2double(readFrame(vr));
    if mod(fno-1, st) ~= 0, continue; end

    % ----- ROI (upper-central band if none provided) -----
    [h,w,~] = size(F);
    if isempty(opts.roi)
        x = round(w*0.20); ww = round(w*0.60);
        y = round(h*0.18); hh = round(h*0.25);
        roi = [x y ww hh];
    else
        roi = opts.roi;
    end
    I = imcrop(F, roi);
    if isempty(I), continue; end

    % ----- Grayscale + local contrast -----
    G  = rgb2gray(I);
    Gs = imgaussfilt(G, 1.0);
    Gs = mat2gray(Gs);
    HP = Gs - imgaussfilt(Gs, 3);      % high-pass (edges/eyelids/iris)
    HP = mat2gray(abs(HP));

    % ----- Motion weighting (frame differencing in ROI) -----
    if isempty(prevG)
        D = zeros(size(Gs));
    else
        D = abs(Gs - prevG);
    end
    prevG = Gs;

    % weight map: edges + motion -> where eyes/eyelids dominate
    W = mat2gray(0.5*HP + 0.5*D);
    % avoid zero weights
    W = 0.6 + 0.4*W;

    % ----- "Eye-open" score: weighted dark fraction in high-pass space -----
    % 1) Threshold HP to bright(1)/dark(0) using per-frame Otsu
    t  = graythresh(HP)*0.9;
    BW = imbinarize(HP, t);          % bright=1, dark=0
    % 2) More dark => more open (iris visible)
    darkFrac = sum((1-BW).*W, 'all') / sum(W, 'all');

    % EWMA smoothing to reduce jitter
    if isempty(ewma), ewma = darkFrac;
    else, ewma = opts.alphaSmooth*darkFrac + (1-opts.alphaSmooth)*ewma;
    end

    scores(end+1,1) = ewma; %#ok<AGROW>
    idx(end+1,1)    = fno;

    % ----- Adaptive thresholding -----
    if numel(scores) == initFrames && isempty(thr)
        % Learn closed/open separator from first seconds:
        % use median of initial scores and set threshold a bit below it
        % (if user started with eyes open, this sets a realistic boundary)
        m = median(scores);
        q1 = prctile(scores,25);
        % pick a conservative threshold
        thr = 0.8*q1 + 0.2*m;
    end
    if isempty(thr)
        % before learned threshold, mark as open (prevents false drowsy)
        closed(end+1,1) = false;
    else
        closed(end+1,1) = (ewma < thr);
    end
end

if isempty(scores), error('No frames processed. Check video path.'); end

% If threshold never learned (very short video), fall back to median*0.7
if isempty(thr), thr = 0.7*median(scores); end

perclos = mean(closed);

% Closed burst rule (continuous closure >= minBurstSec)
runs = diff([0; closed; 0]);
starts = find(runs==1); stops = find(runs==-1)-1;
burstOK = false;
if ~isempty(starts)
    lens = stops - starts + 1;
    maxLen = max(lens);
    burstOK = (maxLen / (fps/st)) >= opts.minBurstSec;
end

isDrowsy = (perclos >= opts.perclosThresh) || burstOK;

% ---- Result struct ----
R.fps = fps;
R.idx = idx;
R.score = scores;
R.closed = closed;
R.perclos = perclos;
R.drowsy = isDrowsy;
if isDrowsy
    if perclos >= opts.perclosThresh
        R.reason = sprintf('PERCLOS %.2f >= %.2f', perclos, opts.perclosThresh);
    else
        R.reason = sprintf('Closed burst >= %.1fs', opts.minBurstSec);
    end
else
    R.reason = sprintf('PERCLOS %.2f < %.2f and no long burst', perclos, opts.perclosThresh);
end

% ---- Visualization ----
figure('Name','Drowsiness (PERCLOS, no CVT)');
subplot(2,1,1);
plot(idx, scores, '-'); hold on; yline(thr,'--');
xlabel('Frame'); ylabel('Eye-open score'); grid on;
legend('Score','Closed threshold','Location','best');
title('Eye openness over time (adaptive)');

subplot(2,1,2);
stairs(idx, closed, 'LineWidth', 1.2); ylim([-0.1 1.1]); grid on;
xlabel('Frame'); ylabel('Closed=1 / Open=0');
title(sprintf('PERCLOS=%.2f | %s', perclos, tern(isDrowsy,'DROWSY','ALERT')));

% Console summary
fprintf('Result: %s — %s (thr=%.3f)\n', tern(isDrowsy,'DROWSY','ALERT'), R.reason, thr);

end

% ---------- helpers ----------
function s = def(s,k,v), if ~isfield(s,k) || isempty(s.(k)), s.(k)=v; end, end
function t = tern(c,a,b), if c, t=a; else, t=b; end, end
