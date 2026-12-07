function chain_to_cal(seed)
% CHAIN_TO_CAL  Rebuild a GN V4 calibration (cal) file from the saved MCMC
%               chain ONLY -- no existing cal file is read.
%
%   chain_to_cal()               all four study seeds
%   chain_to_cal(354317)         one seed
%   chain_to_cal([354317 129622])
%
% PORTABLE: paths derived from this file via mfilename; no absolute paths.
%   HERE    = <this file's folder>              (DBMA/wjb/GNV4 SEED A4)
%   A4DIR   = HERE                              (all A4 inputs and outputs)
%   WJB_DIR = parent of HERE                    (DBMA/wjb)
%   DBMA_DIR= parent of WJB_DIR                 (algorithm functions)
%   MODULES = parent of DBMA_DIR                (Modules and Data3)
%   DATAFILE= <A4DIR>/dataQwjb.txt
%
% WHAT IT DOES (for each seed):
%   1. reads  <seedN>/chain_gnormal_V4_s*.mat   (chain array [T x 28 x 4]).
%      The chain holds 27 parameters + log-density in the last column.
%   2. computes Gelman R-stat directly from the chain (MODELAVG_gelman) to
%      satisfy MODELAVG_end's convergence-check input -- NO cal is loaded.
%   3. calls MODELAVG_end(method='bma', ...) which takes the LAST 90% of the
%      pooled draws (genparset interleaves chains; floor(1/10*N):N) and picks
%      the maximum-log-density draw as MAP.  All MAP-dependent metrics are
%      rebuilt there (ML, loglik, CORR, std, par_unc, Ye, R2, RMSE, R, KGE,
%      pred, pdf_Y, cdf_Y, CRPS/QS/LS/SS/ES, m* scores, coverage, spread).
%   4. postplot_wjb1 adds HH and alpha1.
%   5. writes <seedN>/cal_gnormal_V4_s*.mat in the SAME flat layout as the
%      GNV4SEED0 cal file (cal_T12000_gnormal_V4_s7123.mat), i.e. top-level
%      output / options / method / S / D / y / chain / seed / tag, so that the
%      GNV4SEED0 reader (compute_seed0_bma_dbma.m style) works unchanged.
%
% NOTE: overwrites <seedN>/cal_*.mat if present.  N4/ source files are never
%       read or modified.  The rebuilt MAP uses the last-90% window.
%

% ---------------- relative paths ----------------
HERE     = fileparts(mfilename('fullpath'));
A4DIR    = HERE;
WJB_DIR  = fileparts(A4DIR);
DBMA_DIR = fileparts(WJB_DIR);
MODULES  = fileparts(DBMA_DIR);
SEEDDIR  = A4DIR;
DATAFILE = fullfile(A4DIR,'dataQwjb.txt');

addpath(genpath(MODULES));
set(groot,'DefaultFigureVisible','off');

fprintf('\n============================================================\n');
fprintf('chain_to_cal  %s\n', datestr(now));
fprintf('HERE    = %s\n', HERE);
fprintf('SEEDDIR = %s\n', SEEDDIR);
fprintf('============================================================\n');

% ---------------- seed map ----------------
seedmap = containers.Map( ...
    {'354317','129622','151438','631669'}, ...
    {'seed1','seed2','seed3','seed4'});
allSeeds = [354317 129622 151438 631669];
if nargin < 1 || isempty(seed), seed = allSeeds; end

% ---------------- shared configuration (GN V4) ----------------
method = 'bma';
options.PDF      = 'gen_normal';
options.VAR      = '4';
options.TAU      = '2';
options.alpha    = [0.05:0.05:0.95];
options.print    = 'no';
options.postproc = 'yes';

% calibration data
S = load(DATAFILE);
idx_cal = 1:5479;
D = S(idx_cal,1:9);  y = S(idx_cal,10);

for si = 1:numel(seed)
    s = seed(si); key = num2str(s);
    if ~isKey(seedmap,key)
        fprintf('SKIP seed %d (not one of the four study seeds)\n',s); continue;
    end
    outdir    = fullfile(SEEDDIR, seedmap(key));
    chainFile = fullfile(outdir, sprintf('chain_gnormal_V4_s%d.mat',s));
    calFile   = fullfile(outdir, sprintf('cal_gnormal_V4_s%d.mat',s));
    if ~exist(chainFile,'file')
        fprintf('SKIP seed %d (chain file missing: %s)\n',s,chainFile); continue;
    end

    fprintf('\n=== seed %d -> %s ===\n', s, seedmap(key));
    ch = load(chainFile);
    chain = ch.chain;
    [T, d_all, M] = size(chain);
    fprintf('chain size = %d x %d x %d\n', T, d_all, M);

    % ---- Gelman R-stat from chain (no cal involved) ----
    [hatR, hatRd] = MODELAVG_gelman(chain, T);
    dummy.R_stat = [hatR; hatR];   % MODELAVG_end checks last row, cols 2:d+1
    dummy.MR_stat = [hatRd; hatRd];

    % ---- rebuild calibration via MODELAVG_end (MAP = last 90%) ----
    beta0 = [];                    % ignored for method='bma' (re-derived)
    [~, outF, ~] = MODELAVG_end(method, D, y, beta0, chain, options, dummy);
    outF = postplot_wjb1(method, D, y, options, outF);   % adds HH/alpha1

    % ---- assemble cal structure in GNV4SEED0 flat layout and save ----
    % The GNV4SEED0 reader (compute_seed0_bma_dbma.m) consumes exactly
    % output / method / options / S from the top level.  Reproduce those plus
    % the chain and the key scalars, matching cal_T12000_gnormal_V4_s7123.mat.
    cal = struct();
    cal.output   = outF;                       % top-level 'output' (not outF)
    cal.method   = method;
    cal.options  = options;
    cal.S        = S;                          % full 7670 x 11 data table
    cal.chain    = chain;
    cal.idx_cal  = idx_cal;
    cal.D        = D;
    cal.y        = y;
    cal.seed     = s;
    cal.tag      = sprintf('gnormal_V4_s%d', s);
    cal.shape    = 'gnormal';
    cal.varopt   = '4';
    cal.d        = d_all - 1;
    cal.T        = T;
    cal.loglik   = outF.loglik;
    save(calFile, '-struct', 'cal');

    fprintf('REBUILT cal: loglik(MAP)=%.4f  ML size=%s\n', ...
        outF.loglik, mat2str(size(outF.ML)));
    fprintf('max Rhat=%.4f  MRstat=%.4f  saved -> %s\n', ...
        max(hatR), hatRd, calFile);
end
fprintf('\ndone %s\n', datestr(now));
end
