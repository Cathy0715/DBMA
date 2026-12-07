function [rnd,mu_mix,sigma2_mix] = DBMA_draw(x,xx,D,N,options)
% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %
% This function calculates log-likelihood of DBMA mixture distribution    %
% SYNOPSIS: [rnd,mu_mix,sigma2_mix] = DBMA_draw(x,xx,D,N,options)         %
%  where                                                                  %
%   x          [input] 1xd vector with max. likelihood BMA parameters     %
%   xx         [input] nxk updated weights in DBMA                        %
%   D          [input] nxK matrix with forecasts of ensemble members      %
%   N          [input] number samples drawn BMA mixture distribution      %
%   options    [input] structure with BMA algorithmic variables           %
%   rnd        [outpt] nxN matrix samples drawn DBMA mixture dstribution  %
%   mu_mix     [outpt] nx1 vector mean of DBMA mixture distribution       %
%   sigma2_mix [outpt] nx1 vector variance DBMA mixture distribution      %
% Description: codes are adapted from those in MODELAVG                   %
% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %

if nargin < 4
    error('MODELAVG:DBMA_sample:TooFewInputs',['Requires at least four ' ...
        'input arguments.']);
end

[n,K] = size(D);            % Number of forecasts and number of ensemble members
beta = xx';  
% Unpack weights of member's conditional pdf
for ii=1:n
    mu_mix(ii,1) = D(ii,:) * beta(:,ii);          % target mean
end
rnd = nan(n,N);             % Initialize the random draw from predictive PDF

c = x(K+1:2*K); S = bsxfun(@times,c,abs(D));
S = max(S,eps);     % each element (n x K)-matrix S >= 2.22e-16
S2 = S.^2;          % variance (n x K)-matrix

% Compute parameters and exact variance of DBMA forecast density
switch options.PDF      % Conditional distribution
    case {'tnormal'}  % lognpdf(Mu,S) (impl = 1); lognpdf(Mu,sigma_fxs)
        % Cannot set D equal to mean, no closed form solution for mu
        % Rather we set D equal to mode 
        Mu = abs(D); % a = 0; b = inf; 
        % Compute mean of distributions
        npdf = @(x) 1/sqrt(2*pi) * exp(-1/2*x.^2);
        ncdf = @(x) 1/2 + 1/2*erf(x/sqrt(2)); 
        a = 0; b = inf; alfa = (a - Mu)./S; 
        Z = 1 - ncdf(alfa);
        mu_fxs = Mu + npdf(alfa) .* S ./ Z;
        sigma2_fxs = S.^2 .* (1 + alfa.*ncdf(alfa)./ Z - ( ncdf(alfa)./Z ).^2 );
        % mu_fxs is not equal to mu_fxs as abs(D) is set equal to mode!
%         sigma2_mix = (sigma2_fxs + mu_fxs.^2) * beta - mu_mix.^2;       % CORRECT
        AA=sigma2_fxs + mu_fxs.^2;
        BB=mu_mix.^2;
            for ii=1:n
                sigma2_mix(ii,1) = AA(ii,:) * beta(:,ii) - BB(ii,:);       % taget variance
            end
    case {'lognormal'}  % lognpdf(Mu,S) (impl = 1); lognpdf(Mu,sigma_fxs)
        mu_fxs = D;                                         % Mean each fk
        sigma2_fxs = S2; % Also called "V" for variance 
        A = sigma2_fxs./(D.^2);
        S2 = log(A+1); S = sqrt(S2);
        Mu = log(abs(D)) - S2/2;
        % sigma2_mix = (sigma2_fxs + mu_fxs.^2) * beta - mu_mix.^2; % CORRECT
        AA=sigma2_fxs + mu_fxs.^2;
        BB=mu_mix.^2;
            for ii=1:n
                sigma2_mix(ii,1) = AA(ii,:)* beta(:,ii) - BB(ii,:);       % taget variance
            end
    case {'gen_normal'} % GENERALIZED NORMAL: mean "Mu = D", std. "S", shape "tau"
        d = size(x,2);
        switch options.TAU
            case {'1'} % 1: common value of tau
                tau = x(d);
            case {'2'} % 2: individual tau
                tau = x(d-K+1:d);
        end
        Mu = D;
        sigma2 = S2 .* gamma(3./repmat(tau,n,1)) ./ ...
            gamma(1./repmat(tau,n,1));                           % Variance of fk's
        BB=mu_mix.^2;
        AA=Mu.^2;
        for ii=1:n
        sigma2_mix(ii,1) = (sigma2(ii,:) + AA(ii,:)) * beta(:,ii) - BB(ii,:);        % CORRECT
        end
        case {'gev'}        % GEV(xi,S,Mu)
        % scale parameter "S > 0", and location parameter "Mu"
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
        Mu(1:n,kk) = D(1:n,kk) - S(1:n,kk) * Eul_constant;
        % built-in function to get mean and variance of each GEV component
        [mu_fxs,sigma2_fxs] = gevstat(xi,S,Mu);
        AA=sigma2_fxs + mu_fxs.^2;
        % mu_fxs is equal to abs(D), as requested by setting mean
        BB=mu_mix.^2;
        for ii=1:n
            sigma2_mix(ii,1) = AA(ii,:) * beta(:,ii) -BB(ii,:);       % CORRECT
        end
end
% Now sample
for t = 1:n
    % draw random numbers
    r = rand(N,1); w = cumsum(beta(:,t)');
    % now determine which component of the mixture we need to draw from
    id_mix = K - sum(r<w,2) + 1;
    % Find elements for each component - and number of points each component
    id = cell(1,K); n_id = nan(1,K);
    for k = 1:K
        id{k} = find(id_mix==k); n_id(k) = numel(id{k});
    end
    for k = 1:K
        switch options.PDF % CONDITIONAL DISTRIBUTION
            case {'lognormal'}  % LOGNORMAL: mean "Mu" and std. "S"
                rnd(t,id{k}) = lognrnd(Mu(t,k),S(t,k),[1 n_id(k)]);
            case {'tnormal'}    % TRUNCATED NORMAL: mean "Mu", std. "S", interval "a" and "b"
                rnd(t,id{k}) = tnormrnd(Mu(t,k),S(t,k),a,b,[1 n_id(k)]);
            case {'gen_normal'} % GENERALIZED NORMAL: mean "Mu", std. "S", shape "tau"
                rnd(t,id{k}) = gnormrnd(Mu(t,k),S(t,k),tau(k),[1 n_id(k)]);
        end
    end
end
% Non-negativity of discharge: truncate sampled values at zero (post-processing
% only; parameters and mu_mix/sigma2_mix above are left unchanged).
rnd = max(rnd,0);

