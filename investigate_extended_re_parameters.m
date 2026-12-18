% INVESTIGATE_EXTENDED_RE_PARAMETERS
% Compare parameter settings of the extended energy-vector (rE) models:
%   rE-stitt2016  alpha = 0.1 vs alpha = 0.5
%   rE-kurz2017   delay weight -0.25 dB/ms vs -1 dB/ms
%
% Each variant is re-evaluated from the loudspeaker geometry (no HRTFs or
% stimuli needed) and summarised in one long-form table with R^2, beta_0,
% beta_1 (estimated ~ perceived), MAE and SME for every dataset, the
% combined pool and the combined off-centre pool. SME is the signed mean
% error (mean(model - human) in deg).
%
% Predictions are cached per dataset and variant in their own folder, so the
% main MC_MODEL_OUTPUT_*_GEOMETRY_*.mat caches are never touched.
%
% Output: model_output_data/extended_re_parameters/rE_comparison.csv
%
% AUTHOR: Rapolas Daugintis.

clear;
clc;
setup_paths();

%% Configuration

% Columns: variant id (cache filename token), table label, model id,
% re_cfg field overridden by the variant, value of that field.
% delay_weight_db_per_s is in dB/s: -250 dB/s = -0.25 dB/ms (Kurz & Frank,
% 2017), -1000 dB/s = -1 dB/ms (Frank, 2023).
variants = { ...
    'stitt2016_alpha0p1', 'rE-stitt2016 (alpha=0.1)', 'stitt2016', 'alpha', 0.1; ...
    'stitt2016_alpha0p5', 'rE-stitt2016 (alpha=0.5)', 'stitt2016', 'alpha', 0.5; ...
    'kurz2017_m0p25', 'rE-kurz2017 (-0.25 dB/ms)', 'kurz2017', 'delay_weight_db_per_s', -250; ...
    'kurz2017_m1', 'rE-kurz2017 (-1 dB/ms)', 'kurz2017', 'delay_weight_db_per_s', -1000};

% Must match combined_dataset_ids / off_centre_dataset_ids in
% build_model_output_r2_table.m.
combined_dataset_ids = {'llado2026', 'ramirez2024', 'desena2013', 'frank2013', 'simon2010'};
off_centre_dataset_ids = {'desena2013', 'frank2013', 'llado2026'};

% Must match simon2010_hemisphere / simon2010_materials in
% build_model_output_r2_table.m (fit view; evaluation uses directed conditions).
simon2010_hemisphere = 'separate';
simon2010_materials = {'noise'};

% Settings shared by all variants (same as evaluate_models_for_hrtf.m).
speed_of_sound_mps = 345;
default_alpha = 0.1;
default_delay_weight_db_per_s = -1000;
% Sampling rate that converts the desena2013 filter delays (samples) to
% seconds; the other datasets store their delays in seconds.
desena2013_fs = 44100;
default_fs = 48000;

load_existing = true;
save_output = true;
output_dir = fullfile('model_output_data', 'extended_re_parameters');
save_table_csv = true;
table_csv_filename = 'rE_comparison.csv';

%% Setup

variant_ids = variants(:, 1);
variant_labels = string(variants(:, 2));
variant_model_ids = variants(:, 3);
variant_param_names = variants(:, 4);
variant_param_values = variants(:, 5);
n_variants = numel(variant_ids);
n_datasets = numel(combined_dataset_ids);

missing_off_centre = setdiff(off_centre_dataset_ids, combined_dataset_ids);
if ~isempty(missing_off_centre)
    error('investigate_extended_re_parameters:OffCentrePool', ...
        'Off-centre dataset(s) %s must also be listed in combined_dataset_ids.', ...
        strjoin(missing_off_centre, ', '));
end

if save_output && ~isfolder(output_dir)
    mkdir(output_dir);
end

%% Per-dataset evaluation

pred_by_dataset = cell(n_datasets, n_variants);
resp_by_dataset = cell(n_datasets, 1);
off_centre_mask_by_dataset = cell(n_datasets, 1);

for ds_idx = 1:n_datasets
    dataset_id = combined_dataset_ids{ds_idx};
    fprintf('=== Dataset: %s ===\n', dataset_id);

    % Simon2010 is always evaluated on the directed (separate) conditions;
    % the hemisphere / material view is applied to the predictions below.
    load_opts = struct();
    if strcmp(dataset_id, 'simon2010')
        load_opts.simon2010_hemisphere = 'separate';
    end
    listexp_data = load_listexp_data(dataset_id, 0, load_opts);
    listexp_data.listexp_data_id = dataset_id;

    re_cfg_base = struct( ...
        'speed_of_sound_mps', speed_of_sound_mps, ...
        'delay_weight_db_per_s', default_delay_weight_db_per_s, ...
        'alpha', default_alpha, ...
        'sign_correction', re_get_sign_correction(dataset_id), ...
        'fs', default_fs);
    if strcmp(dataset_id, 'desena2013')
        re_cfg_base.fs = desena2013_fs;
    end

    preds = struct();
    for iv = 1:n_variants
        variant_id = variant_ids{iv};
        re_cfg = re_cfg_base;
        re_cfg.(variant_param_names{iv}) = variant_param_values{iv};

        cache_fn = local_prediction_cache_path(output_dir, dataset_id, variant_id);
        n_signals = numel(listexp_data.avgResponseVector);
        [est_angle, is_cached] = local_load_cached_prediction( ...
            cache_fn, load_existing, re_cfg, n_signals);
        if is_cached
            fprintf('loaded %s\n', cache_fn);
        else
            est_angle = local_evaluate_variant( ...
                variant_model_ids{iv}, dataset_id, listexp_data, re_cfg);
            fprintf('computed %s for %s\n', variant_id, dataset_id);
            if save_output
                local_save_prediction(cache_fn, est_angle, dataset_id, variant_id, ...
                    variant_model_ids{iv}, re_cfg);
                fprintf('saved %s\n', cache_fn);
            end
        end
        preds.(variant_id) = est_angle;
    end

    if strcmp(dataset_id, 'simon2010')
        view_opts = struct('simon2010_materials', {simon2010_materials});
        [listexp_data, preds] = apply_simon2010_hemisphere_view( ...
            listexp_data, simon2010_hemisphere, preds, [], view_opts);
    end

    resp_by_dataset{ds_idx} = listexp_data.avgResponseVector(:);
    for iv = 1:n_variants
        pred_by_dataset{ds_idx, iv} = preds.(variant_ids{iv})(:);
    end
    if ismember(dataset_id, off_centre_dataset_ids)
        off_centre_mask_by_dataset{ds_idx} = ...
            logical(get_off_centre_trial_mask(listexp_data, dataset_id));
        off_centre_mask_by_dataset{ds_idx} = off_centre_mask_by_dataset{ds_idx}(:);
    else
        off_centre_mask_by_dataset{ds_idx} = false(numel(resp_by_dataset{ds_idx}), 1);
    end
end

%% Summary table

% One logical column per subset: each dataset, combined, combined off-centre.
resp_all = vertcat(resp_by_dataset{:});
n_cond_by_dataset = cellfun(@numel, resp_by_dataset);
dataset_idx_all = repelem((1:n_datasets)', n_cond_by_dataset);
subset_masks = [dataset_idx_all == (1:n_datasets), ...
    true(numel(resp_all), 1), ...
    vertcat(off_centre_mask_by_dataset{:})];
subset_labels = [string(combined_dataset_ids(:)); "combined"; "off_centre_combined"];
n_subsets = numel(subset_labels);

n_rows = n_variants * n_subsets;
variant = strings(n_rows, 1);
subset = strings(n_rows, 1);
n = nan(n_rows, 1);
R2 = nan(n_rows, 1);
beta0 = nan(n_rows, 1);
beta1 = nan(n_rows, 1);
MAE = nan(n_rows, 1);
SME = nan(n_rows, 1);

% Rows are grouped by model, then subset, so the two settings of a model sit
% next to each other.
[~, ~, model_group_idx] = unique(variant_model_ids, 'stable');
i_row = 0;
for i_group = 1:max(model_group_idx)
    group_variant_idx = find(model_group_idx == i_group)';
    for i_subset = 1:n_subsets
        subset_mask = subset_masks(:, i_subset);
        for iv = group_variant_idx
            pred_all = vertcat(pred_by_dataset{:, iv});
            metrics = local_compute_fit_metrics(pred_all(subset_mask), resp_all(subset_mask));

            i_row = i_row + 1;
            variant(i_row) = variant_labels(iv);
            subset(i_row) = subset_labels(i_subset);
            n(i_row) = metrics.n;
            R2(i_row) = metrics.r2;
            beta0(i_row) = metrics.beta0;
            beta1(i_row) = metrics.beta1;
            MAE(i_row) = metrics.mae;
            SME(i_row) = metrics.sme;
        end
    end
end

% Round for the saved/displayed table: fit parameters to 2 dp, errors to 1 dp.
R2 = round(R2, 2);
beta0 = round(beta0, 2);
beta1 = round(beta1, 2);
MAE = round(MAE, 1);
SME = round(SME, 1);

summary_table = table(variant, subset, n, R2, beta0, beta1, MAE, SME);

disp('Extended rE parameter comparison (estimated ~ perceived; MAE, SME in deg):');
disp(summary_table);

if save_table_csv
    if ~isfolder(output_dir)
        mkdir(output_dir);
    end
    table_csv_path = fullfile(output_dir, table_csv_filename);
    writetable(summary_table, table_csv_path);
    fprintf('Saved comparison table to: %s\n', table_csv_path);
end

%% Local functions

function cache_fn = local_prediction_cache_path(output_dir, dataset_id, variant_id)
%LOCAL_PREDICTION_CACHE_PATH Cache file for one dataset and parameter variant.
cache_fn = fullfile(output_dir, sprintf('predictions_%s_%s.mat', dataset_id, variant_id));
end

function [est_angle, is_cached] = local_load_cached_prediction( ...
    cache_fn, load_existing, re_cfg, n_signals)
%LOCAL_LOAD_CACHED_PREDICTION Load a cached prediction made with the same re_cfg.
%   A cache made with different settings or a different number of conditions
%   is ignored, so it is recomputed (and overwritten) by the caller.
est_angle = [];
is_cached = false;
if ~load_existing || ~isfile(cache_fn)
    return
end
cached = load(cache_fn);
if isfield(cached, 'est_angle') && isfield(cached, 're_cfg') ...
        && isequal(cached.re_cfg, re_cfg) && numel(cached.est_angle) == n_signals
    est_angle = cached.est_angle;
    is_cached = true;
else
    fprintf('stale cache ignored: %s\n', cache_fn);
end
end

function local_save_prediction(cache_fn, est_angle, dataset_id, variant_id, model_id, re_cfg)
%LOCAL_SAVE_PREDICTION Save one variant's predictions with the settings used.
save(cache_fn, 'est_angle', 'dataset_id', 'variant_id', 'model_id', 're_cfg');
end

function est_angle = local_evaluate_variant(model_id, dataset_id, listexp_data, re_cfg)
%LOCAL_EVALUATE_VARIANT Lateral-angle estimates (deg) of one rE model variant.
n_signals = numel(listexp_data.avgResponseVector);
est_angle = nan(1, n_signals);
for i_signal = 1:n_signals
    meta = re_get_trial_lsp_metadata(dataset_id, listexp_data, i_signal, re_cfg);
    switch model_id
        case 'stitt2016'
            est = re_extended_energy_vector_stitt2016(meta, re_cfg, dataset_id);
        case 'kurz2017'
            est = re_extended_energy_vector_kurz2017(meta, re_cfg);
        otherwise
            error('investigate_extended_re_parameters:UnknownModel', ...
                'Unsupported model id ''%s''. Use ''stitt2016'' or ''kurz2017''.', model_id);
    end
    est_angle(i_signal) = re_cfg.sign_correction * est;
end
end

function metrics = local_compute_fit_metrics(pred, resp)
%LOCAL_COMPUTE_FIT_METRICS Linear-fit and lateral-error metrics of one subset.
%   The fit is estimated ~ perceived (func_errormetrics), so beta0 is the
%   intercept and beta1 the slope. MAE and SME (signed mean error,
%   model - human) come from lateral_angle_error_metrics. Non-finite pairs
%   are dropped.
metrics = struct('n', 0, 'r2', NaN, 'beta0', NaN, 'beta1', NaN, ...
    'mae', NaN, 'sme', NaN);
is_valid = isfinite(pred) & isfinite(resp);
pred = pred(is_valid);
resp = resp(is_valid);
metrics.n = numel(pred);
min_fit_points = 2;
if metrics.n < min_fit_points
    return
end

linear_model = func_errormetrics(pred, struct('avgResponseVector', resp));
metrics.r2 = linear_model.Rsquared.Ordinary;
metrics.beta0 = linear_model.Coefficients.Estimate(1);
metrics.beta1 = linear_model.Coefficients.Estimate(2);

lateral_errors = lateral_angle_error_metrics(pred, resp);
metrics.mae = lateral_errors.meanAbs;
metrics.sme = lateral_errors.bias;
end
