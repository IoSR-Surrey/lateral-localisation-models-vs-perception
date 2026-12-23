function [listexp_view, preds_view, sem_view] = apply_simon2010_hemisphere_view( ...
    listexp_separate, hemisphere_mode, preds, sem, view_opts)
%APPLY_SIMON2010_HEMISPHERE_VIEW Select separate or fold_lr view of simon2010.
%
%   Always simulate/cache on directed (separate) conditions with all
%   materials. This helper builds the analysis/plot view:
%     'separate' - return inputs unchanged
%     'fold_lr'  - load native fold_lr listexp (identical trial aggregation /
%                  SEM / nested bootstrap) and fold predictions with
%                  fold_simon2010_predictions (trial-count weighted).
%
% preds / sem are optional; pass [] or omit when only listexp is needed.
%
% view_opts is an optional struct. view_opts.simon2010_materials (subset of
% {'noise', 'voice', 'cello', 'percu'}; empty/missing = all) restricts the
% perceptual responses to trials with those source materials. The condition
% set is unchanged, so predictions are not sliced; only response means, SEM,
% trial counts (fold weights), and bootstrap arrays change.

if nargin < 3
    preds = struct();
end
if nargin < 4
    sem = struct();
end
if nargin < 5 || isempty(view_opts)
    view_opts = struct();
end
if isempty(preds)
    preds = struct();
end
if isempty(sem)
    sem = struct();
end
materials = {};
if isfield(view_opts, 'simon2010_materials')
    materials = view_opts.simon2010_materials;
end

hemisphere_mode = char(string(hemisphere_mode));
if ~ismember(hemisphere_mode, {'fold_lr', 'separate'})
    error('apply_simon2010_hemisphere_view:BadMode', ...
        'hemisphere_mode must be ''fold_lr'' or ''separate'', got ''%s''.', ...
        hemisphere_mode);
end

if ~isfield(listexp_separate, 'simon2010_hemisphere') ...
        || ~strcmp(listexp_separate.simon2010_hemisphere, 'separate')
    error('apply_simon2010_hemisphere_view:ExpectedSeparate', ...
        'listexp_separate must use simon2010 hemisphere mode ''separate''.');
end

% Material view: reload the directed responses for the selected materials.
% Predictions stay aligned because every material covers every condition.
if ~isempty(materials)
    listexp_materials = load_listexp_data('simon2010', 0, struct( ...
        'simon2010_hemisphere', 'separate', 'simon2010_materials', {materials}));
    listexp_materials.listexp_data_id = 'simon2010';
    if ~isequal(listexp_materials.avgResponse(:, 1:4), listexp_separate.avgResponse(:, 1:4))
        error('apply_simon2010_hemisphere_view:MaterialConditions', ...
            ['simon2010 conditions for material(s) %s differ from the full ' ...
            'simulated condition set, so predictions cannot be aligned.'], ...
            strjoin(string(materials), ', '));
    end
    listexp_separate = listexp_materials;
end

if strcmp(hemisphere_mode, 'separate')
    listexp_view = listexp_separate;
    preds_view = preds;
    sem_view = sem;
    return
end

% fold_lr: reuse the native loader so response means / SEM / nested
% bootstrap arrays match load_simon2010('fold_lr') exactly.
listexp_view = load_listexp_data('simon2010', 0, struct( ...
    'simon2010_hemisphere', 'fold_lr', 'simon2010_materials', {materials}));
listexp_view.listexp_data_id = 'simon2010';
[preds_view, sem_view] = fold_simon2010_predictions( ...
    listexp_separate, listexp_view, preds, sem);
listexp_view.simon2010_hemisphere = 'fold_lr';
end
