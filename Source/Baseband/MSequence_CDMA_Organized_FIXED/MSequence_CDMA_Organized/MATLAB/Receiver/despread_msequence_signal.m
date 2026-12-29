

function softSymbols = despread_msequence_signal(compositeChipStream, C)
% DESPREAD_MSEQUENCE_SIGNAL
% Synchronous multi-user correlator receiver for M-sequence DS-CDMA.
%
% Inputs:
%   compositeChipStream : 1 x (Nbits*SF) composite chip stream
%   C                  : K x SF bipolar user-code matrix (+1/-1)
%
% Output:
%   softSymbols        : K x Nbits despread soft decisions
%
% The receiver assumes:
%   - perfect chip and symbol timing,
%   - the same code phase assignments as the transmitter,
%   - one composite chip stream formed by summing all users.
%
% This function does NOT perform timing acquisition/tracking.

    narginchk(2,2);
    validateattributes(compositeChipStream, {'numeric'}, ...
        {'vector','nonempty','finite'});
    validateattributes(C, {'numeric'}, {'2d','nonempty','finite'});

    if any(~ismember(C(:),[-1 1]))
        error('All user codes must be bipolar (+1/-1).');
    end

    [K,SF] = size(C);
    if mod(numel(compositeChipStream), SF) ~= 0
        error('Composite chip count must be divisible by code length SF.');
    end

    Nbits = numel(compositeChipStream) / SF;

    % Reconstruct one row per transmitted symbol and SF columns per symbol.
    rxChipMatrix = reshape(compositeChipStream(:), SF, Nbits).';

    % Correlate every received symbol with every user's local code.
    % Result before transpose: Nbits x K.
    softSymbols = (rxChipMatrix * C.') / SF;

    % Return K x Nbits to match the project's user-by-bit data convention.
    softSymbols = softSymbols.';
end