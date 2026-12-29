
function [detectedSymbols, detectedBits] = detect_bpsk_symbols(despreadSymbols)
% DETECT_BPSK_SYMBOLS
% Detects BPSK symbols using a zero-threshold detector.
%
% Input:
%   despreadSymbols : K x Nbits matrix
%
% Outputs:
%   detectedSymbols : K x Nbits matrix containing +1 or -1
%   detectedBits    : K x Nbits matrix containing 1 or 0

%% 1. Validate input

if ~isnumeric(despreadSymbols) || isempty(despreadSymbols)
    error('despreadSymbols must be a non-empty numeric matrix.');
end

if ~isreal(despreadSymbols)
    error('despreadSymbols must contain real values.');
end

if any(~isfinite(despreadSymbols(:)))
    error('despreadSymbols must contain only finite values.');
end

if ndims(despreadSymbols) ~= 2
    error('despreadSymbols must be a 2-D matrix.');
end

%% 2. BPSK symbol detection

detectedSymbols = -ones(size(despreadSymbols));

detectedSymbols(despreadSymbols >= 0) = 1;

%% 3. Convert detected symbols into binary bits

detectedBits = double(detectedSymbols == 1);

end
