%% make_leaf_tables.m
% Build Leaf River tables S8 / S9 / Table 7 in the format of manuscript Tables 1/2/6.
%   Table S8 (like Table 1): 6 distributions x 2 variance modes, metrics QS/LS/SS/loglik,
%                             values taken from each configuration's cal file (BMA, cal period).
%   Table S9 (like Table 2): lambda 0.1:0.9, metrics QS/LS/SS/loglik on operational period.
%                             LS/SS are recomputed here (the saved lambda_search CSV lacks them).
%   Table 7  (like Table 6): operational & testing periods, BMA vs DBMA,
%                             metrics R1/QS/LS/SS/CRPS/CRC + NSE/KGE.
% Output Excel files are written next to this script (DBMA/Leaf).
%
% NOTE on sense: QS/LS/SS/CRPS/NSE/KGE/CRC are "larger is better"; R1 is "smaller is better".

clear; close all;
HERE = fileparts(mfilename('fullpath'));          % DBMA/Leaf
DBMA = fileparts(HERE);                            % DBMA
MODULES = fileparts(DBMA);                         % Modules and Data3
addpath(genpath(DBMA));
addpath(fullfile(MODULES,'miscellaneous'));
addpath(fullfile(MODULES,'postprocessing'));

CALTAG = 'lognormal_V4_s46802';                    % manuscript-selected configuration
idx_cal = 1:7890; idx_op = 7891:10520; idx_te = 10521:13150;

%% ===================== Table S8 : 12 configurations (cal) =====================
dists = {'Normal','Lognormal','Generalized normal','Truncated normal','Gamma','Generalized extreme value'};
% tag layout: {VAR3(single), VAR4(group)} for each distribution, in Table-1 column order
t3 = {'normal_V3_s13456','lognormal_V3_s35791','gnormal_V3_s57391', ...
      'tnormal_V3_s79135','gamma_V3_s91357','gev_V3_s23579'};
t4 = {'normal_V4_s24680','lognormal_V4_s46802','gnormal_V4_s68024', ...
      'tnormal_V4_s80246','gamma_V4_s12468','gev_V4_s34680'};
SUBDIR = fullfile(HERE,'Leaf T12000');
metricsS6 = {'QS','LS','SS','BMA log-likelihood'};
tblS6 = cell(6,13);  % header rows will be added on write
for d = 1:6
    for v = 1:2
        tg = t3{d}; if v==2, tg = t4{d}; end
        f = fullfile(HERE,['cal_' tg '.mat']);
        if ~exist(f,'file'), f = fullfile(SUBDIR,['cal_' tg '.mat']); end
        r = load(f); o = r.output;
        col = 1 + (d-1)*2 + (v-1);
        tblS6{1,col} = dists{d};
        vnames = {'Single','Group'};
        tblS6{2,col} = vnames{v};
        tblS6{3,col} = o.mQS;
        tblS6{4,col} = o.mLS;
        tblS6{5,col} = o.mSS;
        tblS6{6,col} = o.loglik;
    end
end
for i=1:4, tblS6{3+i,1} = metricsS6{i}; end
hdr4 = {'Metric','Normal S','Normal G','Lognormal S','Lognormal G', ...
        'Gen. normal S','Gen. normal G','Trunc. normal S','Trunc. normal G', ...
        'Gamma S','Gamma G','GEV S','GEV G'};
% Rebuild as a clean cell with 2 header rows
S6 = cell(8,13);
for d=1:6
    S6(1,2*(d-1)+2)=dists(d); S6(1,2*(d-1)+3)=dists(d);
end
S6(2,1)={'Variance'};
for d=1:6, S6(2,2*(d-1)+2)={'Single'}; S6(2,2*(d-1)+3)={'Group'}; end
S6(3:6,1) = metricsS6';
for d = 1:6
    for v = 1:2
        tg = t3{d};
        if v==2, tg = t4{d}; end
        f = fullfile(HERE,['cal_' tg '.mat']);
        if ~exist(f,'file'), f = fullfile(SUBDIR,['cal_' tg '.mat']); end
        o = load(f).output;
        c = 2*(d-1)+2+(v-1);
        S6{3,c}=round(o.mQS,6); S6{4,c}=round(o.mLS,6);
        S6{5,c}=round(o.mSS,6); S6{6,c}=round(o.loglik,2);
    end
end
S6{7,1}='Note'; S6{7,2}='Values from calibration period; S=VAR3 (single), G=VAR4 (group).';
S6{8,1}='Best'; S6{8,2}='Lognormal Group (selected in manuscript): highest loglik, LS, SS.';

%% ===================== Table S9 : lambda search (op) =====================
% load baseline cal + data
rc = load(fullfile(HERE,['cal_' CALTAG '.mat']));
output = rc.output; options = rc.options; a = rc.a; b = rc.b;
S = rc.S;
D_op = S(idx_op,1:8); y_op = S(idx_op,9);

lams = 0.1:0.1:0.9;
S7 = cell(7,10);
S7(1,:) = [{'lambda'}, num2cell(lams)];
S7(2,:) = [{'QS'},     cell(1,9)];
S7(3,:) = [{'LS'},     cell(1,9)];
S7(4,:) = [{'SS'},     cell(1,9)];
S7(5,:) = [{'BMA log-likelihood'}, cell(1,9)];
S7(6,:) = [{'CRPS (aux)'}, cell(1,9)];
cacheFile = fullfile(HERE,'lambda_recalc_cache.mat');
if exist(cacheFile,'file')
    % reuse cached 9-lambda metrics (avoid ~30 min recompute)
    c = load(cacheFile);
    lamMetrics = c.lamMetrics;
    fprintf('Table S9: loaded cached lambda metrics from %s\n',cacheFile);
else
    lamMetrics = zeros(numel(lams),4);   % [mQS mLS mSS loglik] (mCRPS in col5)
    lamMetrics = zeros(numel(lams),5);   % [mQS mLS mSS loglik mCRPS]
    fprintf('Table S9: recomputing 9 lambda values on operational period...\n');
    for j = 1:numel(lams)
        vj = MOD_DBMA2_line(D_op,y_op,options,a,b,output,lams(j));
        lamMetrics(j,:) = [vj.mQS vj.mLS vj.mSS vj.loglik vj.mCRPS];
        fprintf('  lambda=%.1f  loglik=%.3f  mQS=%.4f  mLS=%.4f  mSS=%.4f\n', ...
                lams(j),vj.loglik,vj.mQS,vj.mLS,vj.mSS);
    end
    save(cacheFile,'lamMetrics');
end
for j = 1:numel(lams)
    S7{2,j+1}=round(lamMetrics(j,1),6);
    S7{3,j+1}=round(lamMetrics(j,2),6);
    S7{4,j+1}=round(lamMetrics(j,3),6);
    S7{5,j+1}=round(lamMetrics(j,4),2);
    S7{6,j+1}=round(lamMetrics(j,5),6);
end
S7{7,1}='Note'; S7{7,2}='lambda*=0.1 by max loglik; mQS peaks at lambda=0.2.';

%% ===================== Table 7 : BMA vs DBMA, op & te =====================
B = load(fullfile(HERE,['bma_results_' CALTAG '.mat']));
M = load(fullfile(HERE,['dbma_results_' CALTAG '.mat']));
T7 = cell(10,5);
T7(1,:) = {'Metrics','Operational period','','Testing period',''};
T7(2,:) = {'','BMA','DBMA','BMA','DBMA'};
metricNames = {'NSE','KGE','QS','LS','SS','CRPS','CRC','R1'};
% field map: NSE=R2, KGE=KGE, QS=mQS, LS=mLS, SS=mSS, CRPS=mCRPS, CRC=CRC, R1=1-alpha1
getv = @(v,name) local_switch_metric(v,name);
for i=1:numel(metricNames)
    nm = metricNames{i};
    T7{2+i,1} = nm;
    T7{2+i,2} = round(getv(B.bmaOp,nm),6);
    T7{2+i,3} = round(getv(M.dbmaOp,nm),6);
    T7{2+i,4} = round(getv(B.bmaTe,nm),6);
    T7{2+i,5} = round(getv(M.dbmaTe,nm),6);
end

%% ===================== write Excel =====================
writecell(S6, fullfile(HERE,'Table_S8.xlsx'));
writecell(S7, fullfile(HERE,'Table_S9.xlsx'));
writecell(T7, fullfile(HERE,'Table_7.xlsx'));
fprintf('\nSaved: Table_S8.xlsx, Table_S9.xlsx, Table_7.xlsx in %s\n', HERE);
disp('DONE make_leaf_tables');

%% -------- local function --------
function out = local_switch_metric(v,nm)
    switch nm
        case 'NSE',  out = v.R2;
        case 'KGE',  out = v.KGE;
        case 'QS',   out = v.mQS;
        case 'LS',   out = v.mLS;
        case 'SS',   out = v.mSS;
        case 'CRPS', out = v.mCRPS;
        case 'CRC',  out = v.CRC;
        case 'R1',   out = 1 - v.alpha1;
        otherwise,   out = NaN;
    end
end
