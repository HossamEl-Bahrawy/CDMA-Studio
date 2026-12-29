

function [estimatedOffset, metrics, candidateOffsets] = ...
    acquire_msequence_timing(receivedChipStream, referenceCode, SF, Nbits)
% ACQUIRE_MSEQUENCE_TIMING
% Estimates a common integer-chip timing offset by noncoherent correlation.
%
% Assumptions:
%   - One known M-sequence is used as a synchronization reference.
%   - The same reference code is repeated once per data symbol.
%   - The received stream contains a leading integer-chip delay and enough
%     trailing samples to test every candidate offset.
%   - Timing is common to all users.
%   - This is acquisition only; it is not continuous timing tracking.
%
% The metric sums abs(correlation) over complete candidate symbol windows.
% Absolute value removes the unknown BPSK data polarity.

    narginchk(4,4);
    validateattributes(receivedChipStream, {'numeric'}, {'vector','nonempty','finite'});
    validateattributes(referenceCode, {'numeric'}, {'vector','numel',SF,'finite'});
    validateattributes(SF, {'numeric'}, {'scalar','integer','positive'});
    validateattributes(Nbits, {'numeric'}, {'scalar','integer','positive'});

    referenceCode = referenceCode(:).';
    if any(~ismember(referenceCode,[-1 1]))
        error('referenceCode must be bipolar (+1/-1).');
    end

    requiredLength = Nbits*SF;
    maxOffset = numel(receivedChipStream)-requiredLength;
    if maxOffset < 0
        error('Received stream is too short for Nbits*SF samples.');
    end

    candidateOffsets = 0:maxOffset;
    metrics = zeros(size(candidateOffsets));

    for q = 1:numel(candidateOffsets)
        first = candidateOffsets(q)+1;
        segment = receivedChipStream(first:first+requiredLength-1);
        symbolMatrix = reshape(segment,SF,Nbits).';

        correlations = symbolMatrix*referenceCode.';
        metrics(q) = sum(abs(correlations));
    end

    [~,idx] = max(metrics);
    estimatedOffset = candidateOffsets(idx);
end