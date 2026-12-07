function options = DCBMA_check(S,options)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Checks user setup and assigns default DCBMA settings                  %%
%%                                                                       %%
%% SYNOPSIS: options = DCBMA_check(S,options)                            %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

options = COPBMA_check(S, options);

if ~isfield(options, 'dynamic_threshold')
    options.dynamic_threshold = 0.5;
end

if ~isfield(options, 'lamda')
    options.lamda = 0.1;
end

if ~isfield(options, 'dynamic_rule')
    options.dynamic_rule = 'pdf_transfer';
end

if options.dynamic_threshold < 0 || options.dynamic_threshold > 1
    error('DCBMA:WrongDynamicThreshold', ...
        'options.dynamic_threshold should be between zero and one');
end

if ~any(strcmp(options.dynamic_rule, {'pdf_transfer'}))
    error('DCBMA:WrongDynamicRule', ...
        'options.dynamic_rule should be ''pdf_transfer''');
end

if options.lamda < 0 || options.lamda > 1
    error('DCBMA:WrongLamda', ...
        'options.lamda should be between zero and one');
end

end
