function compositeSignal = combine_cdma_users(spreadSignals)
% COMBINE_CDMA_USERS
% Combines the spread signals of multiple CDMA users.
%
% Input:
%   spreadSignals: K x Nbits x SF numeric array
%
% Output:
%   compositeSignal: Nbits x SF matrix

    %% 1. Validate Input Type
    if ~isnumeric(spreadSignals)
        error('Input must be numeric.');
    end

    %% 2. Validate Empty Input
    if isempty(spreadSignals)
        error('Input cannot be empty.');
    end

    %% 3. Validate Dimensions
    if ndims(spreadSignals) ~= 3
        error('Input must be a 3D array.');
    end

    %% 4. Validate Dimensions Size
    [K, Nbits, SF] = size(spreadSignals);

    if K < 1 || Nbits < 1 || SF < 1
        error('All dimensions must be positive.');
    end

    %% 5. Validate Finite Values
    if any(~isfinite(spreadSignals(:)))
        error('Input contains NaN or Inf values.');
    end

    %% 6. Combine All Users
    compositeSignal = reshape( ...
        sum(spreadSignals, 1), Nbits, SF);

end