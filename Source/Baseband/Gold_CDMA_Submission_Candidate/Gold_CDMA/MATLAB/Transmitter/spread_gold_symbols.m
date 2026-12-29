function [spreadSignal, userChipStreams, compositeSignal] = spread_gold_symbols(bpskSymbols, C)
% SPREAD_GOLD_SYMBOLS
% Spreads each user's BPSK symbols using its assigned bipolar Gold code.
%
% Inputs:
%   bpskSymbols : K x Nbits, values -1/+1
%   C           : K x SF, bipolar Gold codes, values -1/+1
%
% Outputs:
%   spreadSignal    : K x Nbits x SF
%   userChipStreams : K x (Nbits*SF), serialized per user, symbol by symbol
%   compositeSignal : 1 x (Nbits*SF), synchronous sum of all users
%
% Chip ordering:
%   For each user, all SF chips of symbol 1 are followed by all SF chips
%   of symbol 2, etc. All users are assumed chip- and symbol-synchronous.

    narginchk(2,2);

    if ~isnumeric(bpskSymbols) || isempty(bpskSymbols) || ...
            ~isreal(bpskSymbols) || any(~isfinite(bpskSymbols(:))) || ...
            any(~ismember(bpskSymbols(:),[-1 1]))
        error('bpskSymbols must be a non-empty real matrix containing only -1/+1.');
    end

    if ~isnumeric(C) || isempty(C) || ~isreal(C) || ...
            any(~isfinite(C(:))) || any(~ismember(C(:),[-1 1]))
        error('C must be a non-empty real bipolar code matrix containing only -1/+1.');
    end

    K = size(bpskSymbols,1);
    Nbits = size(bpskSymbols,2);
    if size(C,1) ~= K
        error('Number of rows in C must equal number of users in bpskSymbols.');
    end

    SF = size(C,2);
    spreadSignal = zeros(K,Nbits,SF);
    userChipStreams = zeros(K,Nbits*SF);

    for user = 1:K
        % Each information symbol is multiplied by the user's full code.
        spreadSignal(user,:,:) = reshape( ...
            bpskSymbols(user,:).'.*ones(1,SF), [1 Nbits SF]) .* ...
            reshape(C(user,:),[1 1 SF]);

        % Serialize symbol-major: [symbol 1 chips, symbol 2 chips, ...].
        userChipStreams(user,:) = reshape( ...
            squeeze(spreadSignal(user,:,:)).',1,[]);
    end

    compositeSignal = sum(userChipStreams,1);
end
