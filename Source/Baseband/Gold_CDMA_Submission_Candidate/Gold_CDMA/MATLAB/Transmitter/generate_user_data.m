
function [data, bpskSymbols] = generate_user_data(K, Nbits, seed)
% GENERATE_USER_DATA
% Generates random binary data and corresponding BPSK symbols.
%
% Inputs:
%   K      : Number of users (positive integer)
%   Nbits  : Number of information bits per user (positive integer)
%   seed   : Optional random seed (non-negative integer)
%
% Outputs:
%   data        : K x Nbits binary data matrix (0 or 1)
%   bpskSymbols : K x Nbits BPSK symbols matrix (-1 or +1)
%
% BPSK Mapping:
%   0 -> -1
%   1 -> +1

    %% 1. Validate Number of Users

    if ~isnumeric(K) || ~isreal(K) || ~isscalar(K) || ...
            ~isfinite(K) || K <= 0 || K ~= floor(K)

        error('generate_user_data:InvalidK', ...
            'K must be a positive integer.');
    end

    %% 2. Validate Number of Bits

    if ~isnumeric(Nbits) || ~isreal(Nbits) || ...
            ~isscalar(Nbits) || ~isfinite(Nbits) || ...
            Nbits <= 0 || Nbits ~= floor(Nbits)

        error('generate_user_data:InvalidNbits', ...
            'Nbits must be a positive integer.');
    end

    %% 3. Validate Optional Random Seed

    if nargin >= 3 && ~isempty(seed)

        if ~isnumeric(seed) || ~isreal(seed) || ...
                ~isscalar(seed) || ~isfinite(seed) || ...
                seed < 0 || seed ~= floor(seed) || ...
                seed > 2^32 - 1

            error('generate_user_data:InvalidSeed', ...
                'Seed must be an integer between 0 and 2^32-1.');
        end

        % Create a local random number stream
        stream = RandStream('mt19937ar', 'Seed', double(seed));

        % Generate binary data using the local stream
        data = randi(stream, [0 1], K, Nbits);

    else

        % Use MATLAB's global random number stream
        data = randi([0 1], K, Nbits);

    end

    %% 4. BPSK Modulation

    bpskSymbols = 2 * data - 1;

end
