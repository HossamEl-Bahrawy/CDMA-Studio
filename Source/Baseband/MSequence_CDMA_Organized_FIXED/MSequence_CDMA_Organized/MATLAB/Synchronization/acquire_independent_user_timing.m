

function [estimatedDelays, metrics, candidates] = acquire_independent_user_timing(rx, codeMatrix, maxDelay, numPilotSymbols)
% Controlled data-aided acquisition using known +1 BPSK pilot symbols.
% All users' pilot prefixes overlap, so cross-user interference is measured,
% not assumed away. This is an initial experiment, not a blind synchronizer.
[K,SF] = size(codeMatrix);
rx = rx(:).';
candidates = 0:maxDelay;
metrics = zeros(K,numel(candidates));
for k = 1:K
    template = repmat(codeMatrix(k,:),1,numPilotSymbols);
    E = sum(template.^2);
    for q = 1:numel(candidates)
        tau = candidates(q);
        a = tau+1; b = a+numel(template)-1;
        if b <= numel(rx)
            metrics(k,q) = abs(sum(rx(a:b).*template))/E;
        end
    end
end
estimatedDelays = zeros(1,K);
for k = 1:K
    [~,q] = max(metrics(k,:));
    estimatedDelays(k) = candidates(q);
end
end