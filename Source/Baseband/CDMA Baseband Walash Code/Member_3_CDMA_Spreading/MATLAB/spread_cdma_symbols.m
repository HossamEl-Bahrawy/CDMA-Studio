function spreadSignals = spread_cdma_symbols(bpskSymbols, C)
% SPREAD_CDMA_SYMBOLS  Baseband DS-CDMA spreading of BPSK symbols.
%
%   spreadSignals = spread_cdma_symbols(bpskSymbols, C)
%
%   Multiplies every BPSK symbol of every user by that user's Walsh code:
%
%       S(k,n,i) = B(k,n) * C(k,i)
%
%   Inputs
%     bpskSymbols : K x Nbits matrix of BPSK symbols, values in {-1,+1}
%                   (provided by Member 2). Row k = user k.
%     C           : K x SF matrix of Walsh codes, values in {-1,+1}
%                   (provided by Member 1). Row k = code of user k.
%
%   Output
%     spreadSignals : K x Nbits x SF array of chips, values in {-1,+1}.
%                     spreadSignals(k,n,:) = the SF chips that carry
%                     symbol n of user k.
%
%   Scope: baseband DS spreading only. This function does NOT sum users,
%   add noise, apply pulse shaping, carrier modulation or frequency hopping.
%
%   Member 3 - CDMA Spreading and Transmitter (Stage 1)

    %% 0. Exactly two inputs are required
    narginchk(2, 2);

    %% 1-2. Both inputs must be numeric and non-empty
    if ~isnumeric(bpskSymbols) || ~isnumeric(C)
        error('spread_cdma_symbols:nonNumeric', ...
              'bpskSymbols and C must both be numeric arrays.');
    end
    if isempty(bpskSymbols) || isempty(C)
        error('spread_cdma_symbols:emptyInput', ...
              'bpskSymbols and C must both be non-empty.');
    end
    if ~ismatrix(bpskSymbols) || ~ismatrix(C)
        error('spread_cdma_symbols:notMatrix', ...
              'bpskSymbols (K x Nbits) and C (K x SF) must be 2-D matrices.');
    end

    %% 3. BPSK symbols must be exactly -1 or +1
    if ~all(bpskSymbols(:) == 1 | bpskSymbols(:) == -1)
        error('spread_cdma_symbols:invalidBPSK', ...
              'All BPSK symbols must be -1 or +1.');
    end

    %% 4. Walsh code chips must be exactly -1 or +1
    if ~all(C(:) == 1 | C(:) == -1)
        error('spread_cdma_symbols:invalidWalsh', ...
              'All Walsh code elements must be -1 or +1.');
    end

    %% Read the dimensions
    [K, Nbits]  = size(bpskSymbols);   % users, symbols per user
    [Kc, SF]    = size(C);             % users, chips per symbol

    %% 5. Same number of users in both inputs
    if K ~= Kc
        error('spread_cdma_symbols:userMismatch', ...
              ['Number of users mismatch: bpskSymbols has %d rows ' ...
               'but C has %d rows.'], K, Kc);
    end

    %% 6. Spreading factor = number of columns of C (Walsh length 2^m)
    if SF < 2 || mod(log2(SF), 1) ~= 0
        error('spread_cdma_symbols:invalidSF', ...
              ['Spreading factor SF = size(C,2) = %d is not a valid ' ...
               'Walsh code length (must be a power of two, >= 2).'], SF);
    end

    %% 7. Pre-allocate the output: K x Nbits x SF
    spreadSignals = zeros(K, Nbits, SF);

    %% 8. Spread every symbol of every user with that user's code
    for k = 1:K                              % user index
        userCode = C(k, :);                  % 1 x SF code of user k
        for n = 1:Nbits                      % symbol index
            % One symbol x whole code -> SF chips, stored along dim 3
            spreadSignals(k, n, :) = bpskSymbols(k, n) * userCode;
        end
    end

    %% 9. spreadSignals is returned in the agreed K x Nbits x SF format
end
