%% RUN_STAGE1_TRANSMITTER
% Integrated Stage 1 transmitter chain: Member 1 -> Member 2 -> Member 3.
%
%   Member 1 : [~, C, ortho]       = generate_walsh_codes(SF, K)
%   Member 2 : [data, bpskSymbols] = generate_user_data(K, Nbits, seed)
%   Member 3 : spreadSignals       = spread_cdma_symbols(bpskSymbols, C)
%
% This script regenerates the transmitter output for Member 4.
% It does NOT sum users, add a channel or despread (Members 4 and 5).
%
% Run from any folder: run_stage1_transmitter

clc; clear; close all;

fprintf('=====================================================\\n');
fprintf(' STAGE 1 TRANSMITTER INTEGRATION (Members 1, 2 and 3)\\n');
fprintf('=====================================================\\n\\n');

%% 0. Paths to the other members' modules
[hasMember1, hasMember2] = add_project_paths();
assert(hasMember1, ['generate_walsh_codes.m (Member 1) not found. Put the ' ...
    'Member 1 folder next to Member_3_CDMA_Spreading.']);
assert(hasMember2, ['generate_user_data.m (Member 2) not found. Put the ' ...
    'Member 2 folder next to Member_3_CDMA_Spreading.']);

%% 1. Agreed system parameters
K     = 3;        % number of users
SF    = 8;        % chips per symbol
Nbits = 100000;   % bits per user (updated for BER estimation)
seed  = 1;        % reproducible random data

assert(isscalar(Nbits) && isfinite(Nbits) && ...
       Nbits > 0 && Nbits == floor(Nbits), ...
       'Nbits must be a positive integer.');

%% 2. Member 1 - Walsh codes
[~, C, ortho] = generate_walsh_codes(SF, K);
assert(isequal(size(C), [K SF]), 'Member 1: C must be K x SF.');
assert(isequal(ortho, SF * eye(K)), 'Member 1: codes are not orthogonal.');
assert(isequal(C, [1  1  1  1  1  1  1  1;
                   1 -1  1 -1  1 -1  1 -1;
                   1  1 -1 -1  1  1 -1 -1]), ...
       'Member 1: C is not rows 1-3 of H8 in the agreed order.');
fprintf('[Member 1] C            : %d x %d, C*C'' = %d*I -> OK\\n', size(C), SF);

%% 3. Member 2 - binary data and BPSK symbols
[data, bpskSymbols] = generate_user_data(K, Nbits, seed);
assert(isequal(size(data), [K Nbits]), 'Member 2: data must be K x Nbits.');
assert(isequal(size(bpskSymbols), [K Nbits]), ...
    'Member 2: symbols must be K x Nbits.');
assert(all(bpskSymbols(:) == 1 | bpskSymbols(:) == -1), ...
    'Member 2: symbols must be +/-1.');
assert(isequal(bpskSymbols, 2 * data - 1), ...
    'Member 2: mapping must be 0->-1, 1->+1.');
fprintf('[Member 2] data/symbols: %d x %d, seed %d -> OK\\n', ...
    size(data), seed);

%% 4. Member 3 - DS-CDMA spreading
spreadSignals = spread_cdma_symbols(bpskSymbols, C);
assert(isequal(size(spreadSignals), [K Nbits SF]), ...
    'Member 3: output must be K x Nbits x SF.');

for k = 1:K
    expected = (2 * data(k, :)' - 1) * C(k, :);
    assert(isequal(reshape(spreadSignals(k, :, :), Nbits, SF), expected), ...
        'Member 3: chips of user %d do not match bits x code.', k);
end
fprintf('[Member 3] spreadSignals: %d x %d x %d -> OK\\n', ...
    size(spreadSignals));

%% 5. Hand-over to Member 4
chipStream = reshape(permute(spreadSignals, [1 3 2]), K, Nbits * SF);

resultsDir = fullfile(fileparts(mfilename('fullpath')), '..', 'Results');
if ~exist(resultsDir, 'dir'), mkdir(resultsDir); end

outFile = fullfile(resultsDir, 'Member3_Transmitter_Output.mat');
save(outFile, 'spreadSignals', 'chipStream', 'C', 'bpskSymbols', 'data', ...
     'K', 'SF', 'Nbits', 'seed', '-v7');

fprintf('[Hand-over] saved spreadSignals (%d x %d x %d) and chipStream (%d x %d)\\n', ...
        size(spreadSignals), size(chipStream));
fprintf('            Nbits per user = %d\\n', Nbits);
fprintf('            to Results/Member3_Transmitter_Output.mat\\n\\n');

%% 6. Example: first symbol of each user
for k = 1:K
    fprintf('User %d: bit %d -> b = %+d -> chips [%s]\\n', k, ...
        data(k, 1), bpskSymbols(k, 1), ...
        sprintf('%+d ', reshape(spreadSignals(k, 1, :), 1, SF)));
end
fprintf('\\n');

%% 7. Figures with the real data
plot_spreading_process(bpskSymbols, C, spreadSignals, resultsDir);

fprintf('\\nStage 1 transmitter integration completed successfully.\\n');
