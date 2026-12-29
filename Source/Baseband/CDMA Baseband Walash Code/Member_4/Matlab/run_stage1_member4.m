%% RUN_STAGE1_MEMBER4
% Integration between Member 3 transmitter and Member 4 receiver input.
% Supports any positive integer Nbits while retaining K=3 and SF=8.

clc;
clear;

fprintf('========================================\\n');
fprintf(' MEMBER 4 - CDMA COMBINATION & CHANNEL\\n');
fprintf('========================================\\n\\n');

%% 1. Locate Member 3 output file
member4Dir = fileparts(mfilename('fullpath'));
member4Root = fileparts(member4Dir);
projectRoot = fileparts(member4Root);

member3ResultsDir = fullfile(projectRoot, ...
    'Member_3_CDMA_Spreading', 'Results');

inputFile = fullfile(member3ResultsDir, ...
    'Member3_Transmitter_Output.mat');

assert(exist(inputFile, 'file') == 2, ...
    'Member 3 output file was not found.');

%% 2. Load Member 3 output
loadedData = load(inputFile);

requiredFields = {'spreadSignals', 'K', 'Nbits', 'SF'};
for idx = 1:numel(requiredFields)
    assert(isfield(loadedData, requiredFields{idx}), ...
        'Member 3 output is missing variable: %s', requiredFields{idx});
end

spreadSignals = loadedData.spreadSignals;
K = loadedData.K;
Nbits = loadedData.Nbits;
SF = loadedData.SF;

fprintf('Input loaded successfully.\\n');

%% 3. Verify input configuration
assert(K == 3, 'Incorrect number of users: expected K=3.');
assert(isnumeric(Nbits) && isscalar(Nbits) && isfinite(Nbits) && ...
       Nbits > 0 && Nbits == floor(Nbits), ...
       'Nbits must be a positive integer.');
assert(SF == 8, 'Incorrect spreading factor: expected SF=8.');

assert(isequal(size(spreadSignals), [K Nbits SF]), ...
    'Incorrect spreadSignals dimensions.');

fprintf('Input dimensions: %d x %d x %d\\n', size(spreadSignals));
fprintf('Configuration verified: K=%d, Nbits=%d, SF=%d.\\n', ...
    K, Nbits, SF);

%% 4. Apply Combination and Ideal Channel
[compositeSignal, receivedSignal] = ...
    apply_cdma_channel(spreadSignals);

%% 5. Verify Combination Mathematically
expectedSignal = zeros(Nbits, SF);

for k = 1:K
    expectedSignal = expectedSignal + ...
        reshape(spreadSignals(k,:,:), Nbits, SF);
end

assert(isequal(compositeSignal, expectedSignal), ...
    'Combination mathematical verification failed.');

fprintf('PASS: User combination verified.\\n');

%% 6. Verify Ideal Channel
assert(isequal(compositeSignal, receivedSignal), ...
    'Ideal channel verification failed.');

fprintf('PASS: Ideal channel verified.\\n');

%% 7. Verify output dimensions
assert(isequal(size(compositeSignal), [Nbits SF]), ...
    'Composite signal dimensions are incorrect.');
assert(isequal(size(receivedSignal), [Nbits SF]), ...
    'Received signal dimensions are incorrect.');

fprintf('PASS: Output dimensions verified.\\n');

%% 8. Display results
disp('Composite Signal (R) - First 5 bits:');
disp(compositeSignal(1:min(5,Nbits),:));

disp('Received Signal (Y) - First 5 bits:');
disp(receivedSignal(1:min(5,Nbits),:));

%% 9. Save Member 4 output
resultsDir = fullfile(member4Root, 'Results');
if ~exist(resultsDir, 'dir')
    mkdir(resultsDir);
end

outputFile = fullfile(resultsDir, 'Member4_Channel_Output.mat');

save(outputFile, 'compositeSignal', 'receivedSignal', ...
    'K', 'Nbits', 'SF', '-v7');

fprintf('\\nOutput saved successfully:\\n%s\\n', outputFile);
fprintf('\\n========================================\\n');
fprintf(' MEMBER 4 INTEGRATION COMPLETED\\n');
fprintf('========================================\\n');
