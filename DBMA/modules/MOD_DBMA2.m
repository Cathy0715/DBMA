function [val,D_eval] = MOD_DBMA2(D_eval,y_eval,options,a,b,output,lamda)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% MAin module of DBMA without bias correction                           %%
%%                                                                       %%
%% SYNOPSIS: [val,D_eval] = MOD_DBMA2(D_eval,y_eval,options,a,b...       %%
%%                         output,lamda)                                 %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

[m,K] = size(D_eval);
% Bias correction evaluation ensemble using intercept "a" and slope "b"
% for k = 1:K
%     D_eval(1:m,k) = a(k) + b(k) * D_eval(1:m,k);
% end       % bias correction is not used in WJB

% Extract maximum likelihood values weights, etc.
beta_opt=zeros(m,K);
beta_opt(1,:) = output.ML(1:K);

% calculate the marginal pdf of observation
[pd_pdf] = DBMA_ana_indpdf(output.ML,D_eval, y_eval,options);

% weight updates
for ii=2:length(y_eval)
    beta_opt(ii,:) = output.ML(1:K);
    ed1=max(pd_pdf(ii-1,:));         % find max pdf
    ed2=min(pd_pdf(ii-1,:));         % find min pdf
    id1=find(pd_pdf(ii-1,:)==ed1);   % find arg max pdf 
    id2=find(pd_pdf(ii-1,:)==ed2);   % find arg min pdf 
    idd=find(pd_pdf(ii-1,:)<0.5*(ed1-ed2)+ed2);    % find k belongs to Dt
    beta_opt(ii,id1)=(1-lamda)*sum(beta_opt(ii,idd))+beta_opt(ii,id1);
                                     % weights updated for optimal k
    beta_opt(ii,idd)=beta_opt(ii,idd)*lamda; % weights updated for Dt
    if abs(sum(beta_opt(ii,:))-1)>0.01
        disp("1");
    end
end
val.opt=beta_opt;                    % updated weights

% prediction by DBMA
[val.pred,val.pdf_Y,val.cdf_Y]= DBMA_quantile1(output.ML,beta_opt,D_eval, y_eval,options);
                                     

    % cpmpute loglikelihood of evaluation period
    ni=find(val.pdf_Y==0);
    val.pdf_Y(ni)=0.000000000001;
    AA=log(val.pdf_Y);
    val.loglik = sum(AA);
    % number of alpha values
    na = numel(options.alpha);
    % And now the % observations enclosed - for each alpha value
    for i = 1:na
        val.coverage(1,i) = 100 * ( sum( ( val.pred(:,i) < y_eval ) & ...
            ( y_eval < val.pred(:,2*na - (i-1)) ) ) / m );
        % And now compute width of the largest prediction intervals of alpha
        val.spread(1,i) = mean(val.pred(:,2*na - (i-1)) - val.pred(:,i));
    end
    % Compute scoring rules of BMA distribution forecasts
    val = DBMA_score(output.ML,beta_opt,D_eval,y_eval,options,val);

% Calculate point forecast, RMSE and R (Pearson correlation coefficient)
for ii=1:m
    val.Ye(ii,:) = D_eval(ii,:) * beta_opt(ii,:)';
end
% Compute the mean of the data
Ym_eval = mean(y_eval);
% Compute the total sum of squares
SStot_eval = sum((y_eval - Ym_eval).^2);
% Compute the residuals
e_eval = y_eval - val.Ye;
% Compute the residual sum of squares
SSres_eval = sum(e_eval.^2);
% Compute coefficient of determination
val.R2 = 1 - SSres_eval/SStot_eval;
% Compute RMSE
val.RMSE = sqrt(sum(e_eval.^2)/m); % sqrt(sigma2)?
% Pearson correlation coefficient
val.R = corr(val.Ye,y_eval,'type','Pearson');
% Compute KGE of weighted average BMA forecast
val.KGE = compKGE(y_eval,val.Ye);

end
