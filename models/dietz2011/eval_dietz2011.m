function est_angle = eval_dietz2011(bin_signals, fs, template, window_size, hop_size, Nwindows, use_parallel)
%EVAL_DIETZ2011 Estimate lateral angle per signal with Dietz (2011) via Wierstorf (2013).
%
%   est_angle = EVAL_DIETZ2011(bin_signals, fs, template, window_size,
%   hop_size, Nwindows) runs the AMT wierstorf2013_estimateazimuth function
%   with the dietz2011 binaural model on each analysis window, using the
%   same options as AMT wierstorf2013 ('no_spectral_weighting',
%   'remove_outlier') and the signal sampling rate. Only fine-structure
%   channels (<= 1400 Hz) are used; time samples are selected by the
%   interaural-coherence criterion of Dietz et al. (2011).
%
%   est_angle = EVAL_DIETZ2011(..., use_parallel) sets whether the per-signal
%   loop uses parallel workers (default true; false forces serial).
%
%   Windowing slices the input signal (the AMT function takes a waveform),
%   so the model restarts in every window.
%
%   Inputs
%       bin_signals   Cell array of [nSamples x 2] binaural signals.
%       fs            Sampling rate in Hz.
%       template      ITD-to-angle lookup table (dietz2011 template).
%       window_size   Analysis window length in samples.
%       hop_size      Hop between successive windows in samples.
%       Nwindows      Number of analysis windows.
%       use_parallel  Optional logical (default true).
%
%   Output
%       est_angle    [1 x nSignals] mean estimated angle per signal (deg).

if nargin < 7 || isempty(use_parallel)
    use_parallel = true;
end
maxWorkers = Inf;
if ~use_parallel
    maxWorkers = 0;
end

nSignals = numel(bin_signals);
est_angle = nan(1, nSignals);

parfor (isig = 1:nSignals, maxWorkers)
    bin_stim = bin_signals{isig};

    est_angle_time = nan(Nwindows, 1);
    for itw = 1:Nwindows
        sample_start = 1 + (itw - 1) * hop_size;
        sample_end = window_size + (itw - 1) * hop_size;

        est_angle_time(itw) = wierstorf2013_estimateazimuth( ...
            bin_stim(sample_start:sample_end, :), template, ...
            'dietz2011', 'no_spectral_weighting', 'remove_outlier', 'fs', fs);
    end
    est_angle(isig) = mean(est_angle_time);
end
end
