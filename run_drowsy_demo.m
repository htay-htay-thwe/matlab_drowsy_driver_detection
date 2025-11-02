% run_drowsy_demo.m  
videoFile = 'driver_drowsy.avi';   % or 'driver_alert.avi'

opts = struct( ...
    'eyeThresh',     0.18, ...   % lower -> fewer "closed" frames
    'perclosThresh', 0.40, ...   % 0.40 is common in literature
    'sampleStride',  2,    ...   % process every 2nd frame
    'minBurstSec',   2.0,  ...   % continuous closed >= 2s triggers drowsy
    'roi',           []);        % or [x y w h] if you want a manual eye ROI

R = dt.drowsy_perclos_nocv(videoFile, opts);
disp(R);
