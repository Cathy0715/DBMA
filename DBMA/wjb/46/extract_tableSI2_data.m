function extract_tableSI2_data()
% EXTRACT_TABLESI2_DATA  Standalone data extraction for Table SI2.
%
%   Reads the testing-period ("*_te") rows of the four independent-seed
%   results_summary CSV files and the main-seed CSV, and extracts the ten
%   evaluation metrics of Tables 4 and 6 for BMA and DBMA:
%     NSE, KGE, REP, REV, R1, QS, LS, SS, CRPS, CRC
%
%   Seed identifiers are used ONLY to locate the CSV files; they are never
%   written to the output.  Columns of the output CSV are:
%     Metric, Method, Seed 1-4, Mean, Standard deviation, Main seed
%
%   No model or MCMC calculation is repeated.  Output:
%     <wjb>/46/TableSI2_data.csv   (full precision, 6 decimals)
%
%   Run:  cd wjb/46; extract_tableSI2_data
%   Then: generate_tableSI2  (formats the CSV into TableSI2.xlsx)

HERE = fileparts(mfilename('fullpath'));       % .../wjb/46
WJB  = fileparts(HERE);                        % .../wjb
A4   = fullfile(WJB,'GNV4 SEED A4');

seedDir  = {'seed1','seed2','seed3','seed4'};
seedFile = {'results_summary_s354317.csv','results_summary_s129622.csv', ...
            'results_summary_s151438.csv','results_summary_s631669.csv'};
nSeed = numel(seedDir);

metCols = {'NSE','KGE','REP_abs','REV_abs', ...
           'mRLBL_anal','mQS','mLS','mSS','mCRPS','CRC'};
metLab  = {'NSE','KGE','REP (%)','REV (%)', ...
           ['R' char(8321)],'QS','LS','SS','CRPS','CRC'};
nMet = numel(metCols);
methods = {'BMA','DBMA'};

%% ---------- extraction ----------
V  = zeros(nMet,2,nSeed);      % metric, method, study seed
Vm = zeros(nMet,2);            % metric, method, main seed
for s = 1:nSeed
    f = fullfile(A4,seedDir{s},seedFile{s});
    if ~exist(f,'file'), error('TableSI2: missing %s',f); end
    r = readtable(f,'Delimiter',',','VariableNamingRule','preserve');
    for p = 1:2
        idx = find(strcmp(r.Row,[methods{p} '_te']),1);
        if isempty(idx), error('TableSI2: missing row %s in %s',[methods{p} '_te'],f); end
        for m = 1:nMet
            V(m,p,s) = r.(metCols{m})(idx);
        end
    end
end
fMain = fullfile(WJB,'results_summary_wjb_s7123.csv');
if ~exist(fMain,'file'), error('TableSI2: missing %s',fMain); end
r = readtable(fMain,'Delimiter',',','VariableNamingRule','preserve');
for p = 1:2
    idx = find(strcmp(r.Row,[methods{p} '_te']),1);
    if isempty(idx), error('TableSI2: missing row %s in %s',[methods{p} '_te'],fMain); end
    for m = 1:nMet
        Vm(m,p) = r.(metCols{m})(idx);
    end
end

%% ---------- write CSV ----------
% Numeric-only CSV (no header).  Row order is fixed:
%   for each metric m = 1..nMet, BMA then DBMA (2*nMet rows).
%   Columns: Seed 1..4, Mean, Standard deviation, Main seed.
out = fullfile(HERE,'TableSI2_data.csv');
fid = fopen(out,'w');
for m = 1:nMet
    for p = 1:2
        v = reshape(V(m,p,:),1,[]);
        fprintf(fid,'%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f\n', ...
                v(1),v(2),v(3),v(4),mean(v),std(v,0,2),Vm(m,p));
    end
end
fclose(fid);
fprintf('written: %s\n',out);
end
