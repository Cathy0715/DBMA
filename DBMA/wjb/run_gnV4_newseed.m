%% run_gnV4_newseed.m
% Single-seed DREAM(ZS) sampling for the gnormal V4 (GN V4) BMA model.
% T12000 protocol: method='bma', PDF='gen_normal', VAR='4', TAU='2',
%           K=9, d=27, N=4 chains, T=d*12000=324000 generations,
%           weights on simplex, calibration period S(idx_cal,10), idx_cal=1:5479.
%
% The seed is a four-digit integer drawn at random; it is set explicitly
% with rng(SEED,'twister') so the run is exactly reproducible.
%
% Output files are written to OUT_DIR with the standard T12000 names/variables.
%
% Usage:  run_gnV4_newseed(SEED)      % e.g. run_gnV4_newseed(8422)
%         run_gnV4_newseed()          % draw a new four-digit seed

function run_gnV4_newseed(SEED)

HERE    = fileparts(mfilename('fullpath'));   % <...>/DBMA/wjb
DBMA    = fileparts(HERE);                    % <...>/DBMA
MODULES = fileparts(DBMA);                    % <...>/Modules and Data3
CODE    = fullfile(DBMA,'Leaf');              % MODELAVG_T12000_N4.m lives here
OUT_DIR = HERE;
addpath(CODE); addpath(genpath(DBMA)); addpath(MODULES);
if ~exist(OUT_DIR,'dir'), mkdir(OUT_DIR); end

if nargin < 1 || isempty(SEED)
    SEED = randi([1000,9999]);                % random four-digit seed
end
SEED = double(SEED);

shape  = 'gnormal';
varopt = '4';
tag    = sprintf('%s_V%s_s%d', shape, varopt, SEED);

calFile   = fullfile(OUT_DIR, sprintf('cal_T12000_%s.mat',   tag));
chainFile = fullfile(OUT_DIR, sprintf('chain_T12000_%s.mat', tag));

fprintf('===== GN V4 sampling: %s, seed=%d =====\n', tag, SEED);
fprintf('cal  -> %s\nchain-> %s\n', calFile, chainFile);

if exist(calFile,'file') || exist(chainFile,'file')
    error('Output files already exist for seed %d; choose another seed.', SEED);
end

%% ---- set random seed (the ONLY stochastic input) ----------------------
rng(SEED,'twister');

%% ---- configuration: T12000 GN V4 protocol -----------------------------
method = 'bma';
options.PDF      = 'gen_normal';
options.VAR      = '4';          % individual non-constant variance
options.TAU      = '2';          % own tau for each member
options.alpha    = [0.05:0.05:0.95];
options.print    = 'no';
options.postproc = 'yes';

%% ---- data: daily discharge forecasts + verification -------------------
S = load(fullfile(DBMA, 'dataQwjb.txt'));   % 7670 x 11
idx_cal = 1:5479;                            % calibration period
D = S(idx_cal,1:9);                          % 9 ensemble members
y = S(idx_cal,10);                           % verifying discharge

%% ---- sampling: T12000 protocol (N=4, T=d*12000) -----------------------
t0 = tic;
[phi, output, chain] = MODELAVG_T12000_N4(method, D, y, options);
samplingTime = toc(t0);

d = size(chain,2) - 1;                       % 27
T = size(chain,1);                           % 324000
loglik = output.loglik;
fprintf('sampling done in %.1f s ; d=%d, T=%d, N=%d, loglik=%.4f\n', ...
    samplingTime, d, T, size(chain,3), loglik);

%% ---- postplot: adds HH and alpha1 to output ---------------------------
set(groot,'DefaultFigureVisible','off');
output = postplot_wjb1(method, D, y, options, output);

%% ---- post-processing metrics ------------------------------------------
[ls1, ls2] = size(output.pred);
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

BBA=[]; BBB=[]; kk1=1; kk2=ls2; BBA=output.pred; BBO=y;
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

%% ---- metadata ---------------------------------------------------------
meta = struct();
meta.PDF = options.PDF;
meta.VAR = options.VAR;
meta.TAU = options.TAU;
meta.shape = shape;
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

%% ---- save (cal holds all workspace vars; chain only the chains) -------
save(chainFile, 'chain');
save(calFile);
fprintf('[run_gnV4_newseed %s] DONE in %.1f s ; seed=%d\n', tag, samplingTime, SEED);

end
