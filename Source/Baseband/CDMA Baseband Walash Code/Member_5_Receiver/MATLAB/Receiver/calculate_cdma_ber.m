
function [BER_per_user, BER_overall, bitErrors] = ...
    calculate_cdma_ber(detectedBits, originalBits)

% CALCULATE_CDMA_BER
% Calculates BER for each user and the overall CDMA system.
%
% Inputs:
%   detectedBits : K x Nbits detected binary data
%   originalBits : K x Nbits original binary data
%
% Outputs:
%   BER_per_user : K x 1 BER for each user
%   BER_overall  : Overall BER
%   bitErrors    : Number of bit errors for each user

%% 1. Validate Inputs

if ~isnumeric(detectedBits) || isempty(detectedBits)
    error('detectedBits must be a non-empty numeric matrix.');
end

if ~isnumeric(originalBits) || isempty(originalBits)
    error('originalBits must be a non-empty numeric matrix.');
end

if ~isreal(detectedBits) || ~isreal(originalBits)
    error('Inputs must contain real values.');
end

if any(~isfinite(detectedBits(:))) || ...
        any(~isfinite(originalBits(:)))
    error('Inputs must contain finite values.');
end

if ~isequal(size(detectedBits),size(originalBits))
    error('Input matrices must have identical dimensions.');
end

if any(detectedBits(:) ~= 0 & detectedBits(:) ~= 1)
    error('detectedBits must contain only 0 and 1.');
end

if any(originalBits(:) ~= 0 & originalBits(:) ~= 1)
    error('originalBits must contain only 0 and 1.');
end

%% 2. Calculate Bit Errors

errorMatrix = detectedBits ~= originalBits;

bitErrors = sum(errorMatrix,2);

%% 3. Calculate BER per User

Nbits = size(originalBits,2);

BER_per_user = bitErrors/Nbits;

%% 4. Calculate Overall BER

totalErrors = sum(bitErrors);

totalBits = numel(originalBits);

BER_overall = totalErrors/totalBits;

end
