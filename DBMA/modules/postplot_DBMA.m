function outputave=postplot_DBMA(D,y,options,outputave)

%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

set(0,'defaultTextInterpreter','latex'); %trying to set the default
method=('DBMA');
% Determine the size of the ensemble forecasts
[N_meas,K] = size(D);

if K <= 8
    colororder =  [ 0   0   1   % 1 BLUE
        0   1   1                   % 4 CYAN
        0   .5  0                   % 9 GREEN (dark)
        1   .5  .25                 % 11 ORANGE
        1   0   1                   % 5 MAGENTA (pale)
        .6  .5  .4                  % 15 BROWN (dark)
        0   1   0                   % 2 GREEN (pale)
        0   0   0];                 % 7 BLACK
    %    0.8 0.7 0.6                % 15 BROWN (pale)
else
    clrs = parula; nc = size(clrs,1);
    colororder = clrs(1:floor((nc-1)/K):nc,1:3);
end
n_colors = size(colororder,1);
maxbins = 25;

% Extract confidence levels
g = 1 - options.alpha; gam = sort([ (1-g)/2 , (1-g)/2 + g ]);
g2=1-2*(1-g);

% Define model complexity
if ~isfield(options,'p')
    options.p = zeros(K,1);
end

max_Y = max( [ max(y) max(D) ] ); min_Y = min( [ min(y) min(D) ] );

% -------------------------------------------------------------------------
% ------------ PLOT THE DATA, ENSEMBLE AND MEAN FORECAST  -----------------
% -------------------------------------------------------------------------

% Now plot time series plot of ensemble
figure('units','normalized','outerposition',[0 0 1 1],'color','w');
% Plot the ensemble
HA = plot(D,'linewidth',1.35); hold on;
if K < size(colororder,1)
    for i = 1:K
        set(HA(i),'color',colororder(i,1:3));
    end
end

% Plot the verifying observations
plot(1:N_meas,y,'ro','markersize',6,'linewidth',1,'markerfacecolor','w');

% Plot the averaged prediction
plot(outputave.Ye,'k','linewidth',1.5);

% Define axis
delta_Y = 0.07 * (max_Y - min_Y); min_X = 1; max_X = min(500,N_meas);
% Adjust axis
axis([ min_X max_X min_Y max_Y + delta_Y]);
set(gca,'fontsize',16);

% Add labels
xlabel('Row (index) of training data set','fontsize',18,...
    'interpreter','latex');
ylabel('Forecast','fontsize',18,'interpreter','latex');

% Add own legend
x_loc = min_X + 0.05*(max_X - min_X); y_loc = min_Y + 1*(max_Y - min_Y);
dx = 0.03*(max_X - min_X); dy = 0.04*(max_Y - min_Y);
x1 = x_loc; x2 = x1 + dx;
% Model entries
for k = 1:K
    line([x1 x2],[y_loc y_loc],'color',colororder(k,1:3),...
        'linewidth',4);
    text(x1 + 1.4*dx,y_loc,strcat('Model',{' '},num2str(k)),...
        'interpreter','latex','fontsize',16,'color',colororder(k,1:3));
    y_loc = y_loc - dy;
end
% Second entry
line([x1 x2],[y_loc y_loc],'color','k',...
    'linewidth',4);
text(x1+1.4*dx,y_loc,'$g_{j}^{\bullet}$: Weighted-average prediction',...
    'interpreter','latex','fontsize',16);
% Last entry
y_loc = y_loc - dy;
plot(x1+dx/2,y_loc,'ro','markersize',8,'linewidth',2,...
    'markerfacecolor','w');
text(x1+1.4*dx,y_loc,'Verifying observations',...
    'interpreter','latex','fontsize',16,'color','r');

% Create title
evalstr = strcat('Snapshot of model ensemble (colored lines) and,', ...
    {' '},...
    upper(method),{' '},['mean forecast (black line) and verifying ' ...
    'data (red circles)']);
title(evalstr,'fontsize',18,'interpreter','latex');
% Fontsize of all numbers
set(gca,'fontsize',16);

% -------------------------------------------------------------------------
% --------- QQ-PLOT ---------
% -------------------------------------------------------------------------
% PIT value of observation
PER2=outputave.cdf_Y;
% Theoretical cdf of uniform distribution
[PER1] = RankP(y);   
PPA=sort(PER1);PPB=sort(PER2);
% Calculate the alpha value
outputave.alpha1=1-2*sum(abs(PPA-PPB))/(length(PPA));
% ks test,wether from same distribution. 1-reject, 0-accept
[HH(1,1),PP(1,1)] = kstest(PPB,[PPB,unifcdf(PPB)],0.05);
outputave.HH=HH(1,1);
figure('units','normalized','outerposition',[0 0 1 1],'color','w');
        plot([0,1],[0,1],'k');
        plot([0,1],[0.5,0.5],'k:');
        plot([0.5,0.5],[0,1],'k:');
        hold on;
        plot(PPB,PPA,'B.', 'MarkerSize',1);
        AAC=1.63*sqrt(2)/(length(PPB))^0.5;%%% 1.358-0.05; 1.63-0.1
        mm=[0:0.1:1]';Ban(:,1)=mm-AAC;Ban(:,2)=mm+AAC;
        plot(mm,Ban(:,1),'K--');
        plot(mm,Ban(:,2),'K--');        
        hold off;
        xlabel('PIT');
        ylabel('CDF');
        axis([0,1,0,1]);
        axis square;
evalstr = ('PQQ-plot of DBMA method');
title(evalstr,'fontsize',18,'interpreter','latex');

% -------------------------------------------------------------------------
% --------- CONFIDENCE2 AND PREDICTION INTERVALS OF AVERAGED MODEL ---------
% -------------------------------------------------------------------------

% Open new figure
figure('units','normalized','outerposition',[0 0 1 1],'color','w');
% We start with the gamma% total uncertainty
Fill_Ranges(1:N_meas,outputave.pred(:,1),outputave.pred(:,38),[0.5 0.5 0.5]);
hold on
% Plot the verifying observations
plot(1:N_meas,y,'ro','markersize',6,'linewidth',1,'markerfacecolor','w');
% Plot the averaged prediction
plot(outputave.Ye,'k','linewidth',1.5);
% Define axis
delta_Y = 0.07 * (max_Y - min_Y); min_X = 1; max_X = min(500,N_meas);
% Adjust axis
axis([ min_X max_X min_Y max_Y + delta_Y]);

% Add labels
xlabel('Row (index) of training data set','fontsize',18,...
    'interpreter','latex');
ylabel('Forecast','interpreter','latex','fontsize',18);
% Add own legend
x_loc = min_X + 0.05*(max_X - min_X); y_loc = min_Y + 1*(max_Y - min_Y);
dx = 0.03*(max_X - min_X); dy = 0.07*(max_Y - min_Y);


patch([x_loc x_loc + dx x_loc + dx x_loc],[y_loc y_loc y_loc+dy/2 ...
    y_loc+dy/2],[0.2 0.2 0.2]);
text(x_loc+1.4*dx,y_loc+dy/5,strcat('90% Prediction interval'),'interpreter','latex','fontsize',16, ...
    'color','k');
% Second entry
y_loc = y_loc - dy/1.3;
line([x_loc x_loc+dx],[y_loc y_loc],'color','k',...
    'linewidth',4);
text(x_loc+1.4*dx,y_loc,['Weighted-average ' ...
    'prediction'],...
    'interpreter','latex','fontsize',16);
% Last entry
y_loc = y_loc - dy/1.3;
plot(x_loc+dx/2,y_loc,'ro','markersize',8,'linewidth',2,...
    'markerfacecolor','w');
text(x_loc+1.4*dx,y_loc,'Observations',...
    'interpreter','latex','fontsize',16,'color','r');

set(gca,'fontsize',16);
% -----------------------