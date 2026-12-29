function [estimatedDelays,bestScores,secondScores,scoreMatrix] = ...
    acquire_gold_timing_pilot(rxSignal,pilotChipTemplates,maxDelay)
% ACQUIRE_GOLD_TIMING_PILOT
% Independent matched-filter timing acquisition for known user pilot chips.
%
% rxSignal            : 1 x N composite received chip stream
% pilotChipTemplates  : K x L known bipolar pilot chip waveforms
% maxDelay            : maximum integer-chip delay searched (0:maxDelay)
%
% Returns each user's delay estimate using its known pilot waveform:
% score(k,d) = sum(rx[d:d+L-1] .* template(k,:))/L.
% Pilot polarity is known, so a signed correlation (not abs correlation)
% is used. This is a simple single-user matched-filter search; other users
% appear as multiple-access interference.

narginchk(3,3);
if ~isnumeric(rxSignal) || ~isreal(rxSignal) || isempty(rxSignal) || ...
        any(~isfinite(rxSignal(:)))
    error('rxSignal must be a non-empty finite real numeric vector.');
end
if ~isnumeric(pilotChipTemplates) || ~isreal(pilotChipTemplates) || ...
        isempty(pilotChipTemplates) || any(~isfinite(pilotChipTemplates(:)))
    error('pilotChipTemplates must be a non-empty finite real matrix.');
end
if ~isvector(rxSignal)
    error('rxSignal must be a vector.');
end
if any(~ismember(pilotChipTemplates(:),[-1 1]))
    error('Pilot chip templates must contain only -1/+1.');
end
if ~isscalar(maxDelay) || maxDelay < 0 || maxDelay ~= floor(maxDelay)
    error('maxDelay must be a non-negative integer.');
end

rxSignal = double(rxSignal(:).');
[K,L] = size(pilotChipTemplates);
if numel(rxSignal) < maxDelay+L
    error('rxSignal is too short for the requested delay search.');
end

scoreMatrix = zeros(K,maxDelay+1);
estimatedDelays = zeros(1,K);
bestScores = zeros(1,K);
secondScores = zeros(1,K);

for k = 1:K
    for d = 0:maxDelay
        idx = d+(1:L);
        scoreMatrix(k,d+1) = sum(rxSignal(idx).*pilotChipTemplates(k,:))/L;
    end
    [sortedScores,sortedIdx] = sort(scoreMatrix(k,:),'descend');
    estimatedDelays(k) = sortedIdx(1)-1;
    bestScores(k) = sortedScores(1);
    if numel(sortedScores) >= 2
        secondScores(k) = sortedScores(2);
    end
end
end
