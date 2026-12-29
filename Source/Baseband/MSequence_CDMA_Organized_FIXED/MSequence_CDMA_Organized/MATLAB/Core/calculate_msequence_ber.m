

function [berPerUser, overallBER, bitErrors] = ...
    calculate_msequence_ber(txBits, rxBits)
% CALCULATE_MSEQUENCE_BER BER per user and overall.

    narginchk(2,2);
    validateattributes(txBits, {'numeric'}, {'2d','nonempty'});
    validateattributes(rxBits, {'numeric'}, {'2d','nonempty'});

    if ~isequal(size(txBits),size(rxBits))
        error('Transmitted and received bit matrices must have equal size.');
    end
    if any(~ismember(txBits(:),[0 1])) || any(~ismember(rxBits(:),[0 1]))
        error('Input bit matrices must contain only 0 and 1.');
    end

    bitErrors = sum(txBits ~= rxBits, 2);
    berPerUser = bitErrors / size(txBits,2);
    overallBER = sum(bitErrors) / numel(txBits);
end