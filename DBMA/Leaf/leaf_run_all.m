%% leaf_run_all.m
% Leaf River independent validation case -- BMA sampling, 12 configs.
%
% Protocol (matched to WJB T12000 unless noted):
%   - 6 PDFs (normal, lognormal, gen_normal, tnormal, gamma, gev) x VAR 3/4
%     (= the candidate distributions examined in the Discussion / SI).
%     VAR='4' is the group heteroscedastic variance option used in the
%     manuscript; VAR='3' is the single/common heteroscedastic option.
%   - One FIVE-DIGIT seed per config, saved by seed in the file name.
%   - DREAM(ZS): N=4 chains, T=d*12000 generations (T12000 protocol). One
%     chain file = one sampling run internally holding four MCMC chains.
%   - Leaf-specific: OLS linear bias correction of each member BEFORE
%     sampling, as in the original BMA calibration script.
%   - Vehtari rank/folded Rhat + bulk/tail ESS are computed and recorded.
%   - Configs with an existing chain+cal are skipped.
%
% Paths are relative to this file (derived via mfilename).
% Run with:  leaf_run_all  or  leaf_run_all(4)  (single config).

function leaf_run_all(onlyCfg)
HERE  = fileparts(mfilename('fullpath'));           % .../DBMA/Leaf
DBM   = fileparts(HERE);                            % .../DBMA
MOD   = fileparts(DBM);                             % .../Modules and Data3
OUT   = fullfile(HERE,'Leaf T12000');
if ~exist(OUT,'dir'),    mkdir(OUT);    end
% Leaf-local copies of the sampling/helper functions take precedence.
addpath(genpath(MOD));   % all toolbox modules (DBMA/modules, misc, postproc)
addpath(HERE);           % Leaf-local copies take precedence on the path

if nargin < 1, onlyCfg = []; end

% ---- 12 configs: shape, PDF, VAR, five-digit seed ------------------------
configs = {
  'normal',    'normal',     '3', 13456
  'normal',    'normal',     '4', 24680
  'lognormal', 'lognormal',  '3', 35791
  'lognormal', 'lognormal',  '4', 46802
  'gnormal',   'gen_normal', '3', 57391
  'gnormal',   'gen_normal', '4', 68024
  'tnormal',   'tnormal',    '3', 79135
  'tnormal',   'tnormal',    '4', 80246
  'gamma',     'gamma',      '3', 91357
  'gamma',     'gamma',      '4', 12468
  'gev',       'gev',        '3', 23579
  'gev',       'gev',        '4', 34680
};

% ---- data & Leaf-specific bias correction --------------------------------
S = load(fullfile(DBM,'discharge.txt'));   % 13150 x 9
idx_cal  = 1:7890;
idx_eval = 7891:13150;
D0 = S(idx_cal,1:8); y = S(idx_cal,9);
[D, a, b] = Bias_correction(D0, y);        % OLS linear correction per member
fprintf('DATA: discharge %s ; cal D0 %s -> bias-corrected D %s ; K=%d\n', ...
        mat2str(size(S)),mat2str(size(D0)),mat2str(size(D)),size(D,2));

coreOpts = struct('keepFrac',0.90,'dropLast',true,'antithetic',true, ...
                  'rhatThreshold',1.01,'essThreshold',400);

% ---- manifest ------------------------------------------------------------
manFile = fullfile(OUT,'seeds.csv');
if ~exist(manFile,'file')
  fid=fopen(manFile,'w');
  fprintf(fid,'shape,PDF,VAR,seed,tag,d,T,N,maxRhat,nPass101,minBulkESS,minTailESS,loglik,sec,clock\n');
  fclose(fid);
end

set(groot,'DefaultFigureVisible','off');
idxs = 1:size(configs,1);
if ~isempty(onlyCfg), idxs = onlyCfg(:)'; end

for c = idxs
  if exist(fullfile(OUT,'STOP'),'file')
    fprintf('STOP file found -- exiting early at config %d.\n',c); break;
  end
  shape=configs{c,1}; pdf=configs{c,2}; vr=configs{c,3}; seed=configs{c,4};
  tag = sprintf('%s_V%s_s%d', shape, vr, seed);
  calFile   = fullfile(OUT,['cal_'   tag '.mat']);
  chainFile = fullfile(OUT,['chain_' tag '.mat']);
  diagFile  = fullfile(OUT,['diag_'  tag '.csv']);
  if exist(calFile,'file') && exist(chainFile,'file')
    fprintf('SKIP %s (chain+cal already present)\n',tag); continue;
  end

  opt = struct();
  opt.PDF=pdf; opt.VAR=vr; opt.TAU='2';
  opt.alpha=[0.05:0.05:0.95]; opt.print='no'; opt.postproc='no';
  opt.CPU='yes'; opt.p=[3 4 5 8 8 9 9 13];
  % CORR and par_unc are not used in Leaf postprocessing.
  opt.skip_CORR = true; opt.skip_par_unc = true;

  fprintf('\n===== [%d/%d] %s  seed=%d  PDF=%s VAR=%s =====\n', ...
          find(idxs==c,1), numel(idxs), tag, seed, pdf, vr);
  t0=tic;
  rng(seed,'twister');
  try
    [beta, output, chain] = MODELAVG_T12000_N4('bma', D, y, opt);
  catch e
    fprintf('SAMPLING FAILED %s : %s\n',tag,e.message);
    continue;
  end
  secSamp = toc(t0);
  d = size(chain,2)-1; T = size(chain,1); Nch = size(chain,3);
  loglik = output.loglik;
  fprintf('sampling %.0fs ; d=%d T=%d N=%d loglik=%.2f\n', ...
          secSamp, d, T, Nch, loglik);

  % ---- Vehtari diagnostics -----------------------------------------------
  try
    Dg = rhat_ess_vehtari(chain, coreOpts);
    maxR = max(Dg.rhat); nPass = sum(Dg.rhat<1.01);
    minB = min(Dg.ess_bulk); minT = min(Dg.ess_tail);
    fid=fopen(diagFile,'w');
    fprintf(fid,'param,Rhat,Rhat_rank,Rhat_fold,bulkESS,tailESS\n');
    for j=1:Dg.nparam
      fprintf(fid,'p%d,%.4f,%.4f,%.4f,%.1f,%.1f\n',j, ...
        Dg.rhat(j),Dg.rhat_rank(j),Dg.rhat_fold(j),Dg.ess_bulk(j),Dg.ess_tail(j));
    end
    fclose(fid);
  catch eD
    fprintf('DIAG FAILED %s : %s\n',tag,eD.message);
    maxR=NaN; nPass=-1; minB=NaN; minT=NaN;
  end

  % ---- numerical postprocessing (no figures) -----------------------------
  output = leaf_postproc_noflag('bma', D, y, opt, output);

  % ---- Leaf-style metrics (no year column) -------------------------------
  [~,ls2]=size(output.pred);
  XX=[0.95:-0.05:0.05]*100; SAC=output.coverage';
  CRCA=1-sum((SAC-XX).^2)/sum((XX-mean(XX)).^2);
  kk1=1; kk2=ls2; DIE=zeros(kk2/2,1);
  for i=1:(kk2/2)
    DII=abs(output.pred(:,kk2)-output.pred(:,kk1))./y;
    DIE(i)=mean(DII,'omitnan'); kk1=kk1+1; kk2=kk2-1;
  end
  DIEE=mean(DIE);
  table_res_cal=[output.mQS output.mLS output.mSS output.mCRPS ...
    output.mES output.mRLBL_anal output.mCv_anal ...
    output.coverage(1)/100 output.spread(1) output.loglik ...
    output.RMSE output.R2 output.KGE CRCA DIEE output.HH output.alpha1]';

  meta=struct('shape',shape,'PDF',pdf,'VAR',vr,'TAU','2','seed',seed, ...
    'Tmult',12000,'N',4,'d',d,'T',T,'loglik',loglik, ...
    'samplingTime',secSamp,'tag',tag,'maxRhat',maxR,'minBulkESS',minB, ...
    'minTailESS',minT,'created',datestr(now,'yyyy-mm-dd HH:MM:SS'));

  % ---- save (chain separate; cal = full workspace w/o chain) -------------
  save(chainFile,'chain');
  options = opt;                 %#ok<NASGU>  archive-compatible alias
  method  = 'bma';               %#ok<NASGU>
  save(calFile,'output','options','method','beta','D','y','S', ...
       'idx_cal','idx_eval','a','b','table_res_cal','meta','seed','tag', ...
       'shape','d','T','loglik');

  fid=fopen(manFile,'a');
  fprintf(fid,'%s,%s,%s,%d,%s,%d,%d,%d,%.4f,%d,%.1f,%.1f,%.2f,%.0f,%s\n', ...
    shape,pdf,vr,seed,tag,d,T,4,maxR,nPass,minB,minT,loglik,secSamp, ...
    datestr(now,'yyyy-mm-dd HH:MM:SS'));
  fclose(fid);
  fprintf('DONE %s : maxR=%.4f pass101=%d/... minBulk=%.1f minTail=%.1f  saved\n', ...
          tag,maxR,nPass,minB,minT);
end

fprintf('\nALL LEAF CONFIGS FINISHED\n');
end
