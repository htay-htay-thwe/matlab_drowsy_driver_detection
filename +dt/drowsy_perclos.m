function R = drowsy_perclos(videoFile, opts)
% R = dt.drowsy_perclos(videoFile, opts)
% Simple PERCLOS-based drowsiness detector.
% - videoFile: path to a video (MP4/AVI)
% - opts (optional):
%     .sampleStride  = 2      % process every N-th frame
%     .eyeThresh     = 0.18   % eye-open score threshold (lower = closed)
%     .perclosThresh = 0.40   % % of frames closed to call Drowsy
%     .minBurstSec   = 2.0    % continuous closed seconds triggers drowsy
%
% Output R fields:
%   .fps, .totalFrames, .idx, .closed (logical), .score (eye-open metric)
%   .perclos, .drowsy (logical), .reason (string)

if nargin < 2, opts = struct(); end
opts = def(opts, 'sampleStride', 2);
opts = def(opts, 'eyeThresh', 0.18);
opts = def(opts, 'perclosThresh', 0.40);
opts = def(opts, 'minBurstSec', 2.0);

vr = VideoReader(videoFile);
fps = vr.FrameRate;
stride = max(1, round(opts.sampleStride));
scores  = []; closed = []; idx = [];
fno = 0;

faceDet = vision.CascadeObjectDetector('FrontalFaceCART');
eyeDet  = vision.CascadeObjectDetector('EyePairBig');

while hasFrame(vr)
    fno = fno + 1;
    I = im2double(readFrame(vr));
    if mod(fno-1, stride) ~= 0, continue; end

    % Face detect (coarse)
    bFace = step(faceDet, im2uint8(I));
    if isempty(bFace)
        % fallback: use center crop
        [h,w,~] = size(I);
        bFace = [round(w*0.25), round(h*0.15), round(w*0.5), round(h*0.7)];
    else
        bFace = bFace(1,:); % take the first face
    end
    Iface = imcrop(I, bFace);

    % Eye pair detect inside face
    bEyes = step(eyeDet, im2uint8(Iface));
    if isempty(bEyes)
        % fallback: upper 40% of face
        [hf, wf, ~] = size(Iface);
        roi = [1, 1, wf, round(0.4*hf)];
        Ieyes = imcrop(Iface, roi);
    else
        Ieyes = imcrop(Iface, bEyes(1,:));
    end

    % --- Eye open metric ---
    G = im2double(rgb2gray(Ieyes));
    G = imgaussfilt(G, 1.0);
    % adaptive-ish normalization
    G = mat2gray(G);
    % emphasize iris/eyelids: high-pass + contrast
    HP = imsubtract(G, imgaussfilt(G, 3));
    HP = mat2gray(HP);
    % threshold to count "dark" pixels
    t  = graythresh(HP) * 0.9;
    BW = imbinarize(HP, t);        % 1=bright, 0=dark
    darkFrac = 1 - mean(BW(:));    % more dark = more open eyes

    scores(end+1,1) = darkFrac; %#ok<AGROW>
    closed(end+1,1) = darkFrac < opts.eyeThresh;
    idx(end+1,1)    = fno;
end

if isempty(scores)
    error('No frames processed. Is the video readable?');
end

% PERCLOS over all sampled frames
perclos = mean(closed);

% Burst rule: continuous closed >= minBurstSec
closedBurst = false;
if any(closed)
    % find longest consecutive run of closed==1
    runs = diff([0; closed; 0]);
    starts = find(runs==1);
    stops  = find(runs==-1)-1;
    lens   = stops - starts + 1;
    if ~isempty(lens)
        maxLen = max(lens);
        closedBurst = (maxLen / (fps/stride)) >= opts.minBurstSec;
    end
end

isDrowsy = (perclos >= opts.perclosThresh) || closedBurst;

% Pack results
R.fps = fps;
R.totalFrames = vr.NumFrames;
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

% --- Quick plot ---
figure('Name','Drowsiness (PERCLOS)'); 
subplot(2,1,1);
plot(idx, scores, '-'); hold on;
yline(opts.eyeThresh, '--');
xlabel('Frame'); ylabel('Eye-open score (dark fraction)');
legend('Score','Closed threshold','Location','best'); grid on;
title('Eye openness over time');

subplot(2,1,2);
stairs(idx, closed, 'LineWidth', 1.2); ylim([-0.1 1.1]);
xlabel('Frame'); ylabel('Closed=1, Open=0'); grid on;
txt = sprintf('PERCLOS=%.2f | %s', perclos, tern(isDrowsy,'DROWSY','ALERT'));
title(txt);

% Console summary
if isDrowsy
    fprintf('Result: DROWSY — %s\n', R.reason);
else
    fprintf('Result: ALERT — %s\n', R.reason);
end

end

% ---------- helpers ----------
function s = def(s, k, v)
if ~isfield(s,k) || isempty(s.(k)), s.(k) = v; end
end
function t = tern(cond,a,b), if cond, t=a; else, t=b; end, end
