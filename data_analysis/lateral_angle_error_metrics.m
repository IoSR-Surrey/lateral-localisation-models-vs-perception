function metrics = lateral_angle_error_metrics(est_angle, avgResponseVector)
%LATERAL_ANGLE_ERROR_METRICS Mean, RMS, and bias lateral angle errors.
%   METRICS = LATERAL_ANGLE_ERROR_METRICS(EST_ANGLE, AVGRESPONSEVECTOR)
%   compares model estimates EST_ANGLE to human mean responses
%   AVGRESPONSEVECTOR (degrees) using AMT localizationerror.
%
%   METRICS is a struct with fields:
%     meanAbs - mean absolute lateral error (accabsL), deg
%     rms     - lateral RMS error (rmsL), deg
%     bias    - signed lateral bias (accL), deg
%
%   Target = human response (col 5); response = model estimate (col 7),
%   so bias = mean(model - human). NaN pairs are omitted. Empty or
%   all-NaN inputs return NaN metrics.
%
%   See also localizationerror, func_errormetrics.

est_angle = est_angle(:);
avgResponseVector = avgResponseVector(:);

if numel(est_angle) ~= numel(avgResponseVector)
    error('lateral_angle_error_metrics:Size', ...
        'est_angle (%d) and avgResponseVector (%d) length mismatch.', ...
        numel(est_angle), numel(avgResponseVector));
end

ok = isfinite(est_angle) & isfinite(avgResponseVector);
est_angle = est_angle(ok);
avgResponseVector = avgResponseVector(ok);

metrics = struct('meanAbs', NaN, 'rms', NaN, 'bias', NaN);
if isempty(est_angle)
    return;
end

% localizationerror item list: cols 5/7 are target/response lateral angles.
m = zeros(numel(est_angle), 8);
m(:, 5) = avgResponseVector;
m(:, 7) = est_angle;

metrics.meanAbs = localizationerror(m, 'accabsL');
metrics.rms = localizationerror(m, 'rmsL');
metrics.bias = localizationerror(m, 'accL');
end
