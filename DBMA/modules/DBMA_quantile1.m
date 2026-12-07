function [plimit,pdf_y,cdf_y] = DBMA_quantile1(x,xx,D,y,options)
% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %
% This function calculates the quantiles of DBMA mixture distribution     %
% SYNOPSIS: [pred,pdf_y,cdf_y] = DBMA_quantile1(x,xx,D,y,options)         %
%  where                                                                  %
%   x         [input] 1xd vector with maximum likelihood BMA parameters   %
%   xx        [input] nxk updated weights in DBMA                         %
%   D         [input] nxK matrix with forecasts of ensemble members       %
%   y         [input] nx1 vector with verifying observations              %
%   options   [input] structure with BMA algorithmic variables            %
%   plimit    [outpt] lower and upper end of alpha prediction interval    %
%   pdf_y     [outpt] nx1 vector with pdf of DBMA distribution at y       %
%   cdf_y     [outpt] nx1 vector with cdf of DBMA distribution at y       %
% Description: codes are adapted from those in MODELAVG                   %
% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %

[n,K] = size(D);                    % Unpack number of observations
beta = xx';                         % Updated weights
count = 0;                          % Set counter to zero
[pdf_y,cdf_y] = deal(nan(n,1));     % Initialize PDF and CDF observations

% Unpack alpha values
g = 1-options.alpha; gam = sort([(1-g)/2 , (1-g)/2 + g]); nA = numel(gam);

switch options.VAR      % Variance option
    case {'1'}          % 1: common constant variance
        S = x(K+1) * ones(n,K);
    case {'2'}          % 2: individual constant variance
        S = repmat(x(K+1:2*K),n,1);
    case {'3'} % 3: common non-constant variance
        c = x(K+1); S = c * abs(D); 
    case {'4'} % 4: individual non-constant variance
        c = x(K+1:2*K); S = bsxfun(@times,c,abs(D));
    otherwise
        error('MODELAVG:DBMA_quantile','Unknown variance option');
end

% sigma is positive and initialize density at measured values
S = abs(S);

% calculate cdfs
% codes are adapted from those in MODELAVG
switch options.PDF      % Conditional distribution
    case {'lognormal'}  % lognpdf(Mu,S) (impl = 1); lognpdf(Mu,sigma_fxs)
        logn_impl = 2;
        switch logn_impl
            case 1 % original implementation: works only constant variance
                Mu = log(abs(D)) - S.^2/2; %#ok --> mean is "D"
            case 2 % TEST
                sigma2_fxs = S.^2;
                A = sigma2_fxs./(D.^2);
                S2 = log(A+1); S = sqrt(S2);        %#ok
                Mu = log(abs(D)) - S2/2;            %#ok
        end 
        CDF_str = strcat('Fx = @(x,i,gam)',['beta(1,i) * ' ...
            'logncdf(x,Mu(i,1),S(i,1))']);
        for k = 2:K
            CDF_str = strcat(CDF_str,'+ beta(',num2str(k),[',i) * ' ...
                'logncdf(x,Mu(i,'],num2str(k),'),S(i,',num2str(k),'))');
        end        
    case {'tnormal'}  %% tnormpdf(Mu,S,a,b)

        Mu = abs(D);            %#ok Mode truncated normal     ( matrix )
        a = 0; b = inf;         %#ok Lower and upper end point of support    
        CDF_str = strcat('Fx = @(x,i,gam)',['beta(1,i) * ' ...
            'tnormcdf(x,Mu(i,1),S(i,1),a,b)']);
        for k = 2:K
            CDF_str = strcat(CDF_str,'+ beta(',num2str(k),[',i) * ' ...
                'tnormcdf(x,Mu(i,'],num2str(k),'),S(i,', ...
                num2str(k),'),a,b)');
        end
    case {'gen_normal'}  % gnormpdf(Mu,S,tau)
        Mu = D; d = size(x,2); %#ok Number of members of vector x
        switch options.TAU
            case {'1'} % 1: constant value of delta for all models
                tau = x(d) * ones(1,K);                             %#ok
            case {'2'} % 2: individual delta for each model
                tau = x(d-K+1:d);                                   %#ok        
        end
        CDF_str = strcat('Fx = @(x,i,gam)',['beta(1,i) * ' ...
            'gnormcdf(x,Mu(i,1),S(i,1),tau(1))']);
        for k = 2:K
            CDF_str = strcat(CDF_str,'+ beta(',num2str(k),[',i) * ' ...
                'gnormcdf(x,Mu(i,'],num2str(k),'),S(i,',num2str(k), ...
                '),tau(',num2str(k),'))');
        end
        case {'gev'}  %% gevpdf(xi,S,Mu)
        d = size(x,2); % Number of members of vector x
        switch options.TAU
            case {'1'} % 1: common value of tau
                xi = x(d) * ones(n,K);
            case {'2'} % 2: individual tau
                xi = repmat(x(d-K+1:d),n,1);
        end
        g = @(a,xi) gamma(1 - a*xi);
        Mu = D - (g(1,xi) - 1) .* S./xi;   
        % If xi == 0 --> Mu = abs(D) - S.* Eul_constant
        kk = find(abs(xi(1,1:K)) < eps); 
        Eul_constant = 0.577215664901532860606512090082;
        Mu(1:n,kk) = D(1:n,kk) - S(1:n,kk) * Eul_constant;          %#ok
        % Create string for DBMA mixture of GEV distributions
        CDF_str = strcat('Fx = @(x,i,gam)',['beta(1,i) * ' ...
            'gevcdf(x,xi(i,1),S(i,1),Mu(i,1))']);
        for k = 2:K
            CDF_str = strcat(CDF_str,'+ beta(',num2str(k),[',i) * ' ...
                'gevcdf(x,xi(i,',num2str(k),'),S(i,',num2str(k), ...
                '),Mu(i,'],num2str(k),'))');
        end
end
% Copy mixture cdf to create mixture pdf called fx
PDF_str = CDF_str;
% Now activate the mixture cdf with alfa for root finding
Fx = strcat(CDF_str,'- gam;'); eval(char(Fx));
% Now activate the mixture pdf
PDF_str = strcat(PDF_str,';'); 
PDF_str = strrep(PDF_str,'cdf','pdf');
PDF_str = strrep(PDF_str,',gam',''); 
fx = strrep(PDF_str, ...
    'Fx','fx'); eval(fx);
% Compute PDF and CDF at measured values
for i = 1:n
    pdf_y(i) = fx(y(i),i); cdf_y(i) = Fx(y(i),i,0);
end

% Now loop over each observation and determine DBMA quantiles
% Scheme B: replace the fixed global grid by an adaptive local grid.
% The old grid x=linspace(min(0,2*min(D)),2*max(y),1e5) can fail to bracket
% gam=[alpha/2,1-alpha/2], and interp1 (no extrapolation) then returns NaN.
plimit = nan(n,nA);
nGrid = 2e4;
calc_method = 2;
for i = 1 : n
    % Print progress
    if mod(i,floor(n/25)) == 0
        if i > 1
            fprintf(1, repmat('\b',1,count)); % delete line before
            count = fprintf(['DBMA quantile calculation, %% done: ' ...
                '%3.2f'],100*(i/n));
        end
    end
    switch calc_method
        case 1  % Exact answer using root finding of CDF, but slower
            for z = 1 : nA
%                plimit(i,z) = fzero(@(x) Fx(x,i,gam(z)),abs(mean(D(i,1:K))));
                plimit(i,z) = fzero(@(x) Fx(x,i,gam(z)),y(i));
            end
        case 2  % Approximate answer on adaptive local grid (scheme B)
            % Centre the grid on the mixture mean and scale it by the
            % mixture SD, then expand until the CDF brackets gam.
            w  = beta(:,i);                 % K x 1 DBMA weights at time i
            dv = D(i,1:K)';
            sv = S(i,1:K)';
            mui = sum(w .* dv);
            sdi = sqrt( sum(w .* sv.^2) + sum(w .* (dv - mui).^2) );
            if ~(sdi > 0) || ~isfinite(sdi), sdi = max(abs(dv)); end
            if ~(sdi > 0) || ~isfinite(sdi), sdi = 1; end
            k = 8;
            for trial = 1 : 12
                xg = linspace(mui - k*sdi, mui + k*sdi, nGrid);
                cdf_g = Fx(xg,i,0);         % gam=0 -> raw mixture CDF
                if cdf_g(1) <= gam(1) && cdf_g(end) >= gam(end), break, end
                k = 2 * k;
            end
            jj = find(diff(cdf_g) > 0);     % strictly increasing CDF nodes
            plimit(i,1:nA) = interp1(cdf_g(jj), xg(jj), gam);
    end
end
% Non-negativity of discharge: truncate prediction-interval quantiles at zero
% (post-processing only; pdf_y/cdf_y at observations are left unchanged).
plimit = max(plimit,0);
% fprintf(1,'\n');

end
