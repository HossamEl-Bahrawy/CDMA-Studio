function spreadSignals = spread_hybrid_symbols(bpskSymbols, hybridCodes)
% SPREAD_HYBRID_SYMBOLS Spread BPSK data using arbitrary-length Hybrid codes.
%
% Inputs:
%   bpskSymbols : K x Nbits matrix, chips' symbols in {-1,+1}
%   hybridCodes: K x SF_H matrix, Hybrid Walsh-Gold codes in {-1,+1}
%
% Output:
%   spreadSignals: K x Nbits x SF_H array
%
% Engineering note:
%   The original Walsh spread_cdma_symbols.m validates Walsh SF as a
%   power of two. Hybrid SF values (28, 60, 124, 56, 120, 248) are not
%   necessarily powers of two. Therefore this small integration function
%   applies the same spreading operation without changing the original
%   team function or imposing a Walsh-only SF restriction.

    narginchk(2, 2);

    if ~isnumeric(bpskSymbols) || ~ismatrix(bpskSymbols) || isempty(bpskSymbols)
        error('bpskSymbols must be a non-empty numeric K-by-Nbits matrix.');
    end

    if ~isnumeric(hybridCodes) || ~ismatrix(hybridCodes) || isempty(hybridCodes)
        error('hybridCodes must be a non-empty numeric K-by-SF_H matrix.');
    end

    if size(bpskSymbols, 1) ~= size(hybridCodes, 1)
        error('User count mismatch between data and Hybrid codes.');
    end

    if any(~isfinite(bpskSymbols(:))) || any(~isfinite(hybridCodes(:)))
        error('Inputs must contain finite values only.');
    end

    if ~all(ismember(bpskSymbols(:), [-1 1]))
        error('BPSK symbols must contain only -1 and +1.');
    end

    if ~all(ismember(hybridCodes(:), [-1 1]))
        error('Hybrid codes must contain only -1 and +1.');
    end

    [K, Nbits] = size(bpskSymbols);
    SF_H = size(hybridCodes, 2);

    spreadSignals = zeros(K, Nbits, SF_H);

    for user = 1:K
        spreadSignals(user, :, :) = ...
            reshape(bpskSymbols(user, :).', Nbits, 1, 1) .* ...
            reshape(hybridCodes(user, :), 1, 1, SF_H);
    end
end
