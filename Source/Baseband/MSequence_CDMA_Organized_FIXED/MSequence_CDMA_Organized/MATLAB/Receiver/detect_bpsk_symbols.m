

function [detectedBits, detectedSymbols] = detect_bpsk_symbols(softSymbols)
% DETECT_BPSK_SYMBOLS Hard-decision BPSK detector.
% Project mapping: bit 0 -> -1, bit 1 -> +1.

    narginchk(1,1);
    validateattributes(softSymbols, {'numeric'}, {'2d','nonempty','real'});

    detectedSymbols = ones(size(softSymbols));
    detectedSymbols(softSymbols < 0) = -1;
    detectedBits = double(detectedSymbols > 0);
end