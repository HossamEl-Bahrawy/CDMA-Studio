function result = analyze_code_mismatch(compositeSignal, C, originalBits)
% ANALYZE_CODE_MISMATCH
% Compare correct-code and wrong-code despreading.
%
% Wrong-code model:
% Each receiver user uses another user's Walsh code.

validateattributes(compositeSignal, {'numeric'}, ...
    {'2d','nonempty','real','finite'});

validateattributes(C, {'numeric'}, ...
    {'2d','nonempty','real','finite'});

validateattributes(originalBits, {'numeric','logical'}, ...
    {'2d','nonempty','finite'});

[Nbits, SF] = size(compositeSignal);
[K, codeSF] = size(C);

assert(codeSF == SF, ...
    'Code length must match signal chip dimension.');

assert(isequal(size(originalBits), [K, Nbits]), ...
    'originalBits must have dimensions K x Nbits.');

assert(all(abs(C(:)) == 1), ...
    'Codes must be bipolar (+1/-1).');

assert(all(originalBits(:) == 0 | originalBits(:) == 1), ...
    'originalBits must contain binary values.');

% Correct-code detection
correctSoft = (compositeSignal * C.') / SF;
correctDetected = (correctSoft >= 0).';

% Wrong-code assignment:
% Circularly shift the Walsh code assignments by one user.
wrongC = C([2:K, 1], :);

% Wrong-code detection
wrongSoft = (compositeSignal * wrongC.') / SF;
wrongDetected = (wrongSoft >= 0).';

% Calculate performance metrics
result.correctCode = calculate_metrics( ...
    correctDetected, originalBits);

result.wrongCode = calculate_metrics( ...
    wrongDetected, originalBits);

result.wrongCodes = wrongC;
result.correctSoftSymbols = correctSoft.';
result.wrongSoftSymbols = wrongSoft.';

end


function metrics = calculate_metrics(detectedBits, originalBits)

errors = detectedBits ~= originalBits;

metrics.bitErrorsPerUser = sum(errors, 2);
metrics.berPerUser = mean(errors, 2);
metrics.totalBitErrors = sum(errors(:));
metrics.overallBER = mean(errors(:));
metrics.detectedBits = detectedBits;

end