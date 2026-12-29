%% RUN_GOLD_TRANSMITTER
% Gold CDMA transmitter integration test.
% Uses:
%   - Shahd's generate_m_sequences.m
%   - Jihad's generate_gold_code.m
%   - Member 2's generate_user_data.m
%   - This stage's spread_gold_symbols.m
%
% Assumption: synchronous users, no channel/noise/delay in this stage.

clc; close all;

scriptDir = fileparts(mfilename('fullpath'));
matlabRoot = fileparts(scriptDir);
projectRoot = fileparts(matlabRoot);
addpath(genpath(matlabRoot));

resultsDir = fullfile(projectRoot,'Results');
if ~exist(resultsDir,'dir'), mkdir(resultsDir); end

fprintf('\n====================================================\n');
fprintf(' STANDALONE GOLD CDMA TRANSMITTER VALIDATION\n');
fprintf('====================================================\n');

%% 1. Load the validated Gold codes
validationFile = fullfile(resultsDir,'Gold_Code_Validation_Output.mat');
if ~exist(validationFile,'file')
    error(['Missing %s. Run MATLAB/Tests/run_gold_code_validation.m ' ...
           'successfully before running this transmitter test.'], validationFile);
end
V = load(validationFile,'C','Cbits','userShifts','goldInfo');
C = V.C;
userShifts = V.userShifts;

[K,SF] = size(C);
assert(K == 3 && SF == 31, 'Expected 3 Gold user codes of length 31.');
assert(all(ismember(C(:),[-1 1])), 'Gold code matrix must be bipolar.');

%% 2. Generate information data using Member 2's function
Nbits = 100000;
seed = 2026;
[data,bpskSymbols] = generate_user_data(K,Nbits,seed);

assert(isequal(size(data),[K Nbits]));
assert(isequal(size(bpskSymbols),[K Nbits]));
assert(all(ismember(data(:),[0 1])));
assert(all(ismember(bpskSymbols(:),[-1 1])));
assert(isequal(bpskSymbols,2*data-1));

fprintf('[PASS] Member 2 data/BPSK: %d users x %d bits.\n',K,Nbits);
fprintf('[PASS] BPSK mapping: 0 -> -1, 1 -> +1.\n');

%% 3. Gold spreading
[spreadSignal,userChipStreams,compositeSignal] = ...
    spread_gold_symbols(bpskSymbols,C);

assert(isequal(size(spreadSignal),[K Nbits SF]));
assert(isequal(size(userChipStreams),[K Nbits*SF]));
assert(isequal(size(compositeSignal),[1 Nbits*SF]));

% Direct sample-by-sample verification for all users and a test subset.
checkBits = min(Nbits,100);
for user = 1:K
    expected = bpskSymbols(user,1:checkBits).'.*C(user,:);
    actual = squeeze(spreadSignal(user,1:checkBits,:));
    assert(isequal(actual,expected), ...
        'Gold spreading mismatch for User %d.',user);
end

assert(isequal(compositeSignal,sum(userChipStreams,1)));
fprintf('[PASS] Gold spreading dimensions: %d x %d x %d.\n',K,Nbits,SF);
fprintf('[PASS] Each BPSK symbol is multiplied by its assigned Gold code.\n');
fprintf('[PASS] Synchronous composite chip stream: 1 x %d.\n',numel(compositeSignal));

%% 4. Save transmitter outputs
txInfo.numberOfUsers = K;
txInfo.numberOfBitsPerUser = Nbits;
txInfo.spreadingFactor = SF;
txInfo.userShifts = userShifts;
txInfo.randomSeed = seed;
txInfo.bpskMapping = '0 -> -1, 1 -> +1';
txInfo.spreading = 'spreadSignal(k,i,:) = bpskSymbols(k,i) * C(k,:)';
txInfo.chipSerialization = 'symbol-major, row-wise per user';
txInfo.channelModel = 'ideal synchronous summation; no AWGN or timing offsets';
txInfo.note = ['This validates transmitter generation and spreading only. ' ...
    'Receiver, channel, synchronization and BER are later stages.'];

outputFile = fullfile(resultsDir,'Gold_Transmitter_Output.mat');
save(outputFile,'data','bpskSymbols','C','userShifts','spreadSignal', ...
    'userChipStreams','compositeSignal','txInfo','-v7.3');

%% 5. Plot a short segment of each user's spread signal
nShow = 3;
chipsToShow = nShow*SF;
fig = figure('Color','w','Name','Gold CDMA Spreading');
for user = 1:K
    subplot(K,1,user);
    stairs(0:chipsToShow-1,userChipStreams(user,1:chipsToShow), ...
        'LineWidth',1.1);
    grid on; ylim([-1.2 1.2]); yticks([-1 1]);
    xlabel('Chip index');
    ylabel(sprintf('User %d',user));
    title(sprintf('First %d BPSK symbols after Gold spreading (shift %d)', ...
        nShow,userShifts(user)));
end
sgtitle('Gold CDMA transmitter: per-user spread chip streams');
saveas(fig,fullfile(resultsDir,'Gold_Spreading.png'));

fprintf('\n[SAVED] Results/Gold_Transmitter_Output.mat\n');
fprintf('[SAVED] Results/Gold_Spreading.png\n');
fprintf('\nGOLD CDMA TRANSMITTER VALIDATION: PASS\n');
fprintf('Scope: transmitter only; no channel, receiver, synchronization or BER yet.\n');
