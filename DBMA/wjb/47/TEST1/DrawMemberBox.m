function R = DrawMemberBox()
% DRAWMEMBERBOX  Boxplots of pooled 3-year NSE for the 9 original members
%                (M1-M9) under every V9 scenario, read from V9.mat.
%
%   R = DrawMemberBox()
%
% Layout (three panels, because the scenario range is too wide for one axis):
%   panel 1  BASE + W1-W9 + B1-W9   (no failure,   NSE 0.60-0.98)
%   panel 2  BASE + D1-D5           (mild/extreme onset, NSE -1.1..0.98)
%   panel 3  D6-D9                  (extreme dry,  NSE -133..-0.9)
% Each box contains the 9 original members of one scenario; the number in
% parentheses on the x tick is how many of them have pooled NSE < 0.
% A dashed horizontal line marks the BASE median, and y=0 marks failure.
%
% Output: boxplots_member\  (PNG + long-format CSV) in this same folder.

HERE    = fileparts(mfilename('fullpath'));
MATFILE = fullfile(HERE,'V9.mat');
OUTDIR  = fullfile(HERE,'boxplots_member');
if ~exist(OUTDIR,'dir'), mkdir(OUTDIR); end
set(groot,'DefaultFigureVisible','off');

S = load(MATFILE);
V = S.V9;
nm  = V.member_nse;
scn = V.scenarios;
scens = scn.scenario;
nS = numel(scens);

% ---------- tick labels consistent with DrawHeat --------------------------
lbl = cell(1,nS);
for s=1:nS
    name = scens{s};
    d = scn.delta(s);
    switch name(1)
        case 'D', core = sprintf('D%.2f',1-d);
        case 'W', core = sprintf('W%.2f',1+d);
        case 'B', core = sprintf('B%.2f',d);
        otherwise, core = name;
    end
    lbl{s} = core;
end

% ---------- 9 x nS matrix, rows ordered M1..M9 ----------------------------
X = zeros(9,nS);
fail = zeros(1,nS);
for s=1:nS
    r = nm(strcmp(nm.scenario,scens{s}),:);
    [~,ix] = sort(r.member);
    X(:,s) = r.NSE_pooled(ix);
    fail(s) = sum(X(:,s) < 0);
end
baseMed = median(X(:,1));

% ---------- long-format CSV ----------------------------------------------
% X(:) is column-major: 9 members of scenario 1, then 9 of scenario 2, ...
% so scenario must repeat each name 9 times (not 9 full cycles of all names).
T = table(reshape(repmat(scens(:)',9,1),[],1), reshape(repmat((1:9)',1,nS),[],1), ...
          X(:), reshape(repmat(fail(:)',9,1),[],1), ...
    'VariableNames',{'scenario','member','NSE_pooled','scenario_failed_members'});
writetable(T,fullfile(OUTDIR,'member_nse_box_data.csv'));

% ---------- colour per family --------------------------------------------
cBase = [0.45 0.45 0.45];
cD    = [0.85 0.30 0.25];
cW    = [0.25 0.50 0.80];
cB    = [0.20 0.62 0.36];
cols  = zeros(nS,3);
for s=1:nS
    switch scens{s}(1)
        case 'D', cols(s,:) = cD;
        case 'W', cols(s,:) = cW;
        case 'B', cols(s,:) = cB;
        otherwise, cols(s,:) = cBase;
    end
end

iBase = 1;
iD = find(cellfun(@(c)strncmp(c,'D',1),scens))';
iW = find(cellfun(@(c)strncmp(c,'W',1),scens))';
iB = find(cellfun(@(c)strncmp(c,'B',1),scens))';

make_panel([iBase iW iB],[0.50 1.03], ...
    'BASE + W + B | no member failure',true, ...
    fullfile(OUTDIR,'MemberNSE_box_noFailure_WB.png'));
make_panel([iBase iD(1:5)],[-1.25 1.03], ...
    'BASE + D0.90-D0.50 | failure onset',true, ...
    fullfile(OUTDIR,'MemberNSE_box_D_mild.png'));
make_panel(iD(6:9),[-138 2], ...
    'D0.40-D0.10 | extreme dry (BASE median 0.977 off scale)',false, ...
    fullfile(OUTDIR,'MemberNSE_box_D_extreme.png'));

% ---------- member-wise view: BASE vs scenarios (no-failure subset) -------
fig = figure('Color','w','Position',[60 60 1200 520]);
grp = [iBase iW iB iD(1:3)];
labels = arrayfun(@(m)sprintf('M%d',m),(1:9)','UniformOutput',false);
% grouped by member: each member has one box across the 22 no-failure scenarios
boxplot(X(:,grp)','labels',labels,'colors',repmat(cBase,9,1), ...
        'jitter',0.4,'symbol','o','Widths',0.55);
yline(baseMed,'k--','BASE median','LineWidth',1);
hline = yline(0,'r--','NSE=0');
hline.Color = [0.8 0.2 0.2];
ylabel('pooled 3-year NSE','FontName','Microsoft YaHei');
title('Each member across BASE + W + B + D0.90-D0.70 (no failure)', ...
      'FontName','Microsoft YaHei','FontSize',12);
set(gca,'FontSize',9,'YLim',[0.45 1.03]);
grid on;
print(fig,fullfile(OUTDIR,'MemberNSE_box_byMember.png'),'-dpng','-r170');
close(fig);

fprintf('DrawMemberBox saved figures and CSV into %s\n',OUTDIR);
fprintf('failed members: D=%s | W=%s | B=%s\n', ...
    mat2str(fail(iD)),mat2str(fail(iW)),mat2str(fail(iB)));
R = struct('X',X,'labels',{lbl},'fail',fail,'baseMed',baseMed,'outdir',OUTDIR);
end

% ------------------------------------------------------------------------- %
function make_panel(idx,ylim,ttl,showBase,outfile)
HERE = fileparts(mfilename('fullpath'));
load(fullfile(HERE,'V9.mat'),'V9');
nm = V9.member_nse; scens = V9.scenarios.scenario;
scn = V9.scenarios;
nS = numel(scens);
lbl = cell(1,nS);
for s=1:nS
    d = scn.delta(s); name = scens{s};
    switch name(1)
        case 'D', core = sprintf('D%.2f',1-d);
        case 'W', core = sprintf('W%.2f',1+d);
        case 'B', core = sprintf('B%.2f',d);
        otherwise, core = name;
    end
    lbl{s} = core;
end
X = zeros(9,nS);
for s=1:nS
    r = nm(strcmp(nm.scenario,scens{s}),:);
    [~,ix] = sort(r.member);
    X(:,s) = r.NSE_pooled(ix);
end
fail = sum(X<0,1);
cols = zeros(nS,3);
for s=1:nS
    switch scens{s}(1)
        case 'D', cols(s,:) = [0.85 0.30 0.25];
        case 'W', cols(s,:) = [0.25 0.50 0.80];
        case 'B', cols(s,:) = [0.20 0.62 0.36];
        otherwise, cols(s,:) = [0.45 0.45 0.45];
    end
end
tl = cellfun(@(s,f)sprintf('%s(%d)',s,f),lbl(idx),num2cell(fail(idx)),'UniformOutput',false);
fig = figure('Color','w','Position',[60 60 max(1000,110*numel(idx)) 540]);
boxplot(X(:,idx),'labels',tl,'colors',cols(idx,:),'jitter',0.35, ...
        'symbol','o','Widths',0.55);
if showBase
    yline(median(X(:,1)),'k--','BASE median','LineWidth',1);
    yline(0,'r--','NSE=0','LineWidth',1);
else
    yline(0,'r--','NSE=0','LineWidth',1);
end
ylabel('pooled 3-year NSE','FontName','Microsoft YaHei');
title(ttl,'FontName','Microsoft YaHei','FontSize',12);
xlabel('scenario (bracket = failed original members, 0-9)', ...
       'FontName','Microsoft YaHei','FontSize',9);
set(gca,'FontSize',8,'YLim',ylim);
xtickangle(60);
grid on;
print(fig,outfile,'-dpng','-r170');
close(fig);
end
