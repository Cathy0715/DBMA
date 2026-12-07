%% export_figure7_data.m
% Export the plot data of manuscript Figure 7 (model weights) to Excel.
% Each row is one day; each column is one model (top-to-bottom order as in
% the figure: M6 ... M1, HYMOD, GR4J, XAJ).
% All paths are derived from this file (relative to the wjb folder).

clear; close all; clc;
here = fileparts(mfilename('fullpath'));

B = load(fullfile(here, 'bma_results_wjb_s7123.mat'));
D = load(fullfile(here, 'dbma_results_wjb_s7123.mat'));

wFix = B.output.ML(1:9);
Wop  = repmat(wFix, size(D.dbmaOp.opt, 1), 1);
Wte  = repmat(wFix, size(D.dbmaTe.opt, 1), 1);

% 9 rows (models, top-down as plotted) x N columns (days)
M = { ...
    flipud(Wop'), ...
    flipud(D.dbmaOp.opt'), ...
    flipud(Wte'), ...
    flipud(D.dbmaTe.opt')};

sheets = {'BMA_op', 'DBMA_op', 'BMA_te', 'DBMA_te'};
models = {'M6', 'M5', 'M4', 'M3', 'M2', 'M1', 'HYMOD', 'GR4J', 'XAJ'};
outFile = fullfile(here, 'Figure07_data.xlsx');

for p = 1:numel(M)
    Bmat = M{p};
    nDays = size(Bmat, 2);

    % First row = header; each following row = one day.
    C = cell(nDays + 1, numel(models) + 1);
    C{1, 1} = 'Day';
    C(1, 2:end) = models(:)';
    C(2:end, 1) = num2cell((1:nDays)');
    C(2:end, 2:end) = num2cell(Bmat');

    writecell(C, outFile, 'Sheet', sheets{p});
    fprintf('sheet %-8s : %d daily rows x %d model columns\n', sheets{p}, nDays, numel(models));
end

fprintf('saved %s\n', outFile);
