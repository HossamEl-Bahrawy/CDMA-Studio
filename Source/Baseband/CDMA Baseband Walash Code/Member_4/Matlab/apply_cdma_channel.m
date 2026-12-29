
function [compositeSignal, receivedSignal] = ...
    apply_cdma_channel(spreadSignals)
% APPLY_CDMA_CHANNEL
% Combines CDMA users and applies an ideal noiseless channel.
%
% Input:
%   spreadSignals: K x Nbits x SF
%
% Outputs:
%   compositeSignal: Nbits x SF
%   receivedSignal: Nbits x SF

    %% 1. Combine All Users
    compositeSignal = combine_cdma_users(spreadSignals);

    %% 2. Check Combined Signal
    if any(~isfinite(compositeSignal(:)))
        error('Combined signal contains NaN or Inf values.');
    end

    %% 3. Apply Ideal Noiseless Channel
    receivedSignal = compositeSignal;

end
