function result = analyze_chip_offset(compositeSignal, C, originalBits)
%ANALYZE_CHIP_OFFSET Measure BER under a common receiver chip-timing error.
%
% The composite chip stream is delayed by each integer offset from 0 to
% SF-1 chips. Zero padding is inserted at the beginning and the final
% samples are discarded. The resulting stream is segmented into the
% receiver's unchanged Nbits x SF decision windows and despread with C.
%
% This models a common timing displacement of the received composite
% waveform relative to the receiver's local chip/code timing. It is a
% discrete chip-offset experiment, not a fractional-chip timing model.

validateattributes(compositeSignal, {'numeric'}, ...
    {'2d','nonempty','real','finite'});
validateattributes(C, {'numeric'}, ...
    {'2d','nonempty','real','finite'});
validateattributes(originalBits, {'numeric','logical'}, ...
    {'2d','nonempty','finite'});

[Nbits, SF] = size(compositeSignal);
[K, codeSF] = size(C);

assert(codeSF == SF, 'Code length must match signal chip dimension.');
assert(isequal(size(originalBits), [K, Nbits]), ...
    'originalBits must have dimensions K x Nbits.');
assert(all(abs(C(:)) == 1), 'Codes must be bipolar (+1/-1).');
assert(all(originalBits(:) == 0 | originalBits(:) == 1), ...
    'originalBits must contain only binary values.');

% Convert Nbits x SF matrix to a serial chip stream:
% bit 1's SF chips, then bit 2's SF chips, and so on.
txChipStream = reshape(compositeSignal.', [], 1);

offsets = 0:(SF-1);
berPerUser = zeros(K, numel(offsets));
overallBER = zeros(1, numel(offsets));
bitErrorsPerUser = zeros(K, numel(offsets));

for idx = 1:numel(offsets)
    offset = offsets(idx);

    if offset == 0
        rxChipStream = txChipStream;
    else
        rxChipStream = [zeros(offset, 1); ...
            txChipStream(1:end-offset)];
    end

    % Receiver keeps its original symbol/chip boundaries.
    rxFrames = reshape(rxChipStream, SF, Nbits).';

    % Despread using the original local Walsh codes.
    softSymbols = (rxFrames * C.') / SF;  % Nbits x K
    detectedBits = (softSymbols >= 0).';  % K x Nbits

    errors = detectedBits ~= originalBits;
    bitErrorsPerUser(:, idx) = sum(errors, 2);
    berPerUser(:, idx) = mean(errors, 2);
    overallBER(idx) = mean(errors(:));
end

result.offsets = offsets;
result.berPerUser = berPerUser;
result.overallBER = overallBER;
result.bitErrorsPerUser = bitErrorsPerUser;
result.Nbits = Nbits;
result.K = K;
result.SF = SF;

end
