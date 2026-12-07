function [pd_pdf] = DBMA_ana_indpdf(x,D,y,options)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Calculate the marginal pdf of observation                             %%
%%                                                                       %%
%% SYNOPSIS: [pd_pdf] = DBMA_ana_indpdf(x,D,y,options)                   %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

[n,K] = size(D);                    % Unpack number of models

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

% calculate pdfs
% codes are adapted from those in MODELAVG
S = abs(S);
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
       for ii=1:n
            for k=1:K
                pd_pdf(ii,k) = lognpdf(y(ii),Mu(ii,k),S(ii,k));
            end
       end        
    case {'tnormal'}  %% tnormpdf(Mu,S,a,b)

        Mu = abs(D);            %#ok Mode truncated normal     ( matrix )
        a = 0; b = inf;         %#ok Lower and upper end point of support    
       for ii=1:n
            for k=1:K
                pd_pdf(ii,k) = tnormpdf(y(ii),Mu(ii,k),S(ii,k),a,b);
            end
       end
    case {'gen_normal'}  % gnormpdf(Mu,S,tau)
            Mu = D; d = size(x,2); %#ok Number of members of vector x
            switch options.TAU
                case {'1'} % 1: constant value of delta for all models
                    tau = x(d) * ones(1,K);                             %#ok
                case {'2'} % 2: individual delta for each model
                    tau = x(d-K+1:d);                                   %#ok        
            end
           for ii=1:n
                for k=1:K
                    pd_pdf(ii,k) = gnormpdf(y(ii),Mu(ii,k),S(ii,k),tau(k));
                end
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
        for ii=1:n          
                for k=1:K   
                    pd_pdf(ii,k) = gevpdf(y(ii),xi(ii,k),S(ii,k),Mu(ii,k));
                end
        end
           
end
end
