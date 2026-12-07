%% run_newseed.m
% Standalone single-seed DREAM(ZS) sampling script for WJB BMA configurations.
%
% This script follows the structure of run_gnV4_newseed.m. Edit the USER
% SETTINGS block and then run this file directly. No input arguments are needed.
%
% To reproduce the marginal-distribution cases, edit only:
%   options.PDF
%   options.VAR
%
% Supported options.PDF values:
%   'normal'      -> normal
%   'lognormal'   -> lognormal
%   'gen_normal'  -> generalized normal; output tag is 'gnormal'
%   'tnormal'     -> truncated normal
%   'gamma'       -> gamma
%   'gev'         -> generalized extreme value
%   'gpareto'     -> generalized Pareto
%
% Supported options.VAR values: 1, 2, 3, 4.
% options.TAU is used by 'gen_normal', 'gev' and 'gpareto'.
%
% Protocol: method='bma', N=4 chains, T=d*12000 generations,
%           weights on simplex, calibration period S(idx_cal,10), idx_cal=1:5479.
%
% Output names follow:
%   chain_T12000_<shape>_V<var>_s<SEED>.mat
%   cal_T12000_<shape>_V<var>_s<SEED>.mat

clear;
clc;

%% ---- paths --------------------------------------------------------------
HERE    = fileparts(mfilename('fullpath'));   % <...>/DBMA/wjb
DBMA    = fileparts(HERE);                    % <...>/DBMA
MODULES = fileparts(DBMA);                    % <...>/Modules and Data3
CODE    = fullfile(DBMA,'Leaf');              % MODELAVG_T12000_N4.m lives here
addpath(CODE); addpath(genpath(DBMA)); addpath(MODULES);

%% ---- USER SETTINGS ------------------------------------------------------
% Change options.PDF and options.VAR here, then run this file directly.

options.PDF = 'normal';       % 'normal'/'lognormal'/'gen_normal'/'tnormal'/'gamma'/'gev'/'gpareto'
options.VAR = 3;              % 1, 2, 3 or 4
options.TAU = '2';            % used by 'gen_normal', 'gev' and 'gpareto'

SEED = randi([1000,9999]);    % new four-digit seed by default
% SEED = 8422;                % uncomment this line to use a fixed seed

SUBDIR = '';                  % '' writes to this folder; e.g. 'chains' writes to ./chains

%% ---- normalize user settings --------------------------------------------
options.PDF = lower(strtrim(char(options.PDF)));

switch options.PDF
    case 'normal'
        shapeTag = 'normal';
    case 'lognormal'
        shapeTag = 'lognormal';
    case {'gen_normal','gnormal','gennormal'}
        options.PDF = 'gen_normal';
        shapeTag = 'gnormal';
    case 'tnormal'
        shapeTag = 'tnormal';
    case 'gamma'
        shapeTag = 'gamma';
    case 'gev'
        shapeTag = 'gev';
    case {'gpareto','gp','genpareto'}
        options.PDF = 'gpareto';
        shapeTag = 'gpareto';
    otherwise
        error('Unsupported options.PDF. See the USER SETTINGS block of run_newseed.m.');
end

if isnumeric(options.VAR)
    varTag = num2str(options.VAR);
else
    varTag = strtrim(char(options.VAR));
end
if ~ismember(varTag, {'1','2','3','4'})
    error('options.VAR must be 1, 2, 3 or 4.');
end
options.VAR = varTag;

options.TAU = strtrim(char(options.TAU));

SEED = double(SEED);
if ~isscalar(SEED) || ~isfinite(SEED) || SEED ~= floor(SEED)
    error('SEED must be a single finite integer.');
end

SUBDIR = strtrim(char(SUBDIR));
if isempty(SUBDIR)
    OUT_DIR = HERE;
else
    if ~isempty(regexp(SUBDIR,'^([A-Za-z]:[\\/]|\\\\|[\\/])','once'))
        error('SUBDIR must be relative to the folder containing run_newseed.m.');
    end
    OUT_DIR = fullfile(HERE, SUBDIR);
end
if ~exist(OUT_DIR,'dir'), mkdir(OUT_DIR); end

tag = sprintf('%s_V%s_s%d', shapeTag, varTag, SEED);
calFile   = fullfile(OUT_DIR, sprintf('cal_T12000_%s.mat',   tag));
chainFile = fullfile(OUT_DIR, sprintf('chain_T12000_%s.mat', tag));

fprintf('===== BMA sampling: %s, seed=%d =====\n', tag, SEED);
fprintf('PDF  -> %s ; VAR -> %s ; TAU -> %s\n', options.PDF, options.VAR, options.TAU);
fprintf('cal  -> %s\nchain-> %s\n', calFile, chainFile);

if exist(calFile,'file') || exist(chainFile,'file')
    error('Output files already exist for %s; change SEED or SUBDIR.', tag);
end

%% ---- set random seed (the ONLY stochastic input) -----------------------
rng(SEED,'twister');

%% ---- configuration: T12000 protocol ------------------------------------
method = 'bma';
options.alpha    = [0.05:0.05:0.95];
options.print    = 'no';
options.postproc = 'yes';

%% ---- data: daily discharge forecasts + verification -------------------
S = load(fullfile(DBMA, 'dataQwjb.txt'));   % 7670 x 11
idx_cal = 1:5479;                           % calibration period
D = S(idx_cal,1:9);                         % 9 ensemble members
y = S(idx_cal,10);                          % verifying discharge

%% ---- sampling: T12000 protocol (N=4, T=d*12000) ------------------------
t0 = tic;
[phi, output, chain] = MODELAVG_T12000_N4(method, D, y, options);
samplingTime = toc(t0);

d = size(chain,2) - 1;
T = size(chain,1);
loglik = output.loglik;
fprintf('sampling done in %.1f s ; d=%d, T=%d, N=%d, loglik=%.4f\n', ...
    samplingTime, d, T, size(chain,3), loglik);

%% ---- postplot: adds HH and alpha1 to output ----------------------------
set(groot,'DefaultFigureVisible','off');
output = postplot_wjb1(method, D, y, options, output);

%% ---- post-processing metrics -------------------------------------------
[ls1, ls2] = size(output.pred); %#ok<ASGLU>
YYcal = S(idx_cal,11);

NSE1=zeros(15,1); EF1=zeros(15,1); EV1=zeros(15,1); ET1=zeros(15,1);
for ii=1:15
    idd = find(YYcal==ii+1989);
    QM = output.Ye(idd);
    QS = y(idd);
    [NSE1(ii),EF1(ii),EV1(ii),ET1(ii)] = ErrAna1(QS,QM,length(QS));
end
NSEcal = mean(NSE1); ETcal = mean(abs(ET1));
EFcal  = mean(abs(EF1)); EVcal = mean(abs(EV1));

XX(:,1) = [0.95:-0.05:0.05]*100;
SAC = output.coverage';
CRCA = 1 - sum((SAC-XX).^2)/sum((XX-mean(XX)).^2);

BBA=[]; BBB=[]; kk1=1; kk2=ls2; BBA=output.pred; BBO=y; %#ok<ASGLU>
DIE=zeros(kk2/2,1);
for i=1:(kk2/2)
    BBB(:,1)=BBA(:,kk1); BBB(:,2)=BBA(:,kk2);
    DII = abs(BBB(:,2)-BBB(:,1))./BBO;
    DIE(i) = mean(DII,'omitnan');
    kk1=kk1+1; kk2=kk2-1;
end
DIEE = mean(DIE);

table_res_cal = [ output.mQS output.mLS output.mSS output.mCRPS ...
    output.mES output.mRLBL_anal output.mCv_anal ...
    output.coverage(1)/100 output.spread(1) output.loglik ...
    output.RMSE output.R2 output.KGE NSEcal EFcal EVcal ETcal ...
    CRCA DIEE output.HH output.alpha1 ]';

%% ---- metadata ----------------------------------------------------------
meta = struct();
meta.PDF = options.PDF;
meta.VAR = options.VAR;
meta.TAU = options.TAU;
meta.shape = shapeTag;
meta.seed = SEED;
meta.Tmult = 12000;
meta.N = 4;
meta.d = d;
meta.T = T;
meta.loglik = loglik;
meta.samplingTime = samplingTime;
meta.tag = tag;
meta.calFile = calFile;
meta.chainFile = chainFile;
meta.created = datestr(now, 'yyyy-mm-dd HH:MM:SS');

%% ---- save (cal holds all workspace vars; chain only the chains) --------
save(chainFile, 'chain');
save(calFile);
fprintf('[run_newseed %s] DONE in %.1f s ; seed=%d\n', tag, samplingTime, SEED);
