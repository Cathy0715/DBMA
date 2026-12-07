function [CRC, CR, nominalCoverage] = COPBMA_crc(output, nominalCoverage)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Coverage reliability coefficient for MODELAVG-style coverage curves   %%
%%                                                                       %%
%% SYNOPSIS: [CRC,CR,nominalCoverage] = COPBMA_crc(output)               %%
%%           [CRC,CR] = COPBMA_crc(output,nominalCoverage)               %%
%%  where                                                                %%
%%   output          [input] structure returned by COPBMA_eval           %%
%%   nominalCoverage [input] nominal coverages matched to output.coverage %%
%%   CRC             [output] coverage reliability coefficient            %%
%%   CR              [output] empirical coverage ratio                    %%
%%                                                                       %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

if nargin < 2 || isempty(nominalCoverage)
    nominalCoverage = (0.95:-0.05:0.05)';
end

CR = output.coverage(:) / 100;
nominalCoverage = nominalCoverage(:);

if numel(CR) ~= numel(nominalCoverage)
    error('COPBMA:WrongCRCSize', ...
        'output.coverage and nominalCoverage should have the same length');
end

den = sum((nominalCoverage - mean(nominalCoverage)).^2);
CRC = 1 - sum((CR - nominalCoverage).^2) / den;

end
