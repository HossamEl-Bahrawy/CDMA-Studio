function results = run_sync_analysis()
%RUN_SYNC_ANALYSIS Validate CDMA receiver sensitivity to code/timing errors.
%
% Expected location:
% Member_5_Receiver/MATLAB/Performance_Analysis/Synchronization_Analysis/
%
% Loads Member 3 transmitter output, reconstructs the noiseless composite
% chip signal, and runs:
%   1) Perfect synchronization baseline
%   2) Deliberate spreading-code mismatch
%   3) Receiver chip-timing offset from 0 to SF-1 chips
%
% This script does NOT modify transmitter, channel, or receiver source files.

clc;
fprintf('\n==============================================\n');
fprintf('       CDMA RECEIVER SYNCHRONIZATION ANALYSIS\n');
fprintf('==============================================\n');

scriptDir = fileparts(mfilename('fullpath'));
performanceDir = fileparts(scriptDir);
member5MatlabDir = fileparts(performanceDir);
member5Dir = fileparts(member5MatlabDir);
projectRoot = fileparts(member5Dir);

member3File = fullfile(projectRoot, ...
    'Member_3_CDMA_Spreading', 'Results', ...
    'Member3_Transmitter_Output.mat');

if ~isfile(member3File)
    error(['Cannot find Member 3 transmitter output:\n%s\n' ...
        'Check project folder names and file location.'], member3File);
end

S = load(member3File);
requiredFields = {'C','data','K','SF','Nbits','spreadSignals'};
for i = 1:numel(requiredFields)
    if ~isfield(S, requiredFields{i})
        error('MAT file is missing required variable: %s', requiredFields{i});
    end
end

C = S.C;
data = S.data;
K = S.K;
SF = S.SF;
Nbits = S.Nbits;
spreadSignals = S.spreadSignals;

assert(isequal(size(data), [K, Nbits]), ...
    'data must have dimensions K x Nbits.');
assert(isequal(size(C), [K, SF]), ...
    'C must have dimensions K x SF.');
assert(size(spreadSignals,1) == K && ...
       size(spreadSignals,2) == Nbits && ...
       size(spreadSignals,3) == SF, ...
    'spreadSignals must have dimensions K x Nbits x SF.');

% Reconstruct the noiseless synchronous composite signal.
compositeSignal = squeeze(sum(spreadSignals, 1));
assert(isequal(size(compositeSignal), [Nbits, SF]), ...
    'Reconstructed composite signal has unexpected dimensions.');

fprintf('K = %d | SF = %d | Nbits/User = %d\n', K, SF, Nbits);
fprintf('Channel: noiseless (synchronization effects isolated)\n\n');

% Test 1: Perfect synchronization reference.
baseline = analyze_code_mismatch(compositeSignal, C, data);
fprintf('Perfect synchronization baseline: BER = %.8g\n', ...
    baseline.correctCode.overallBER);

% Test 2: Deliberately mismatched spreading codes.
codeResults = analyze_code_mismatch(compositeSignal, C, data);
fprintf('\nCode mismatch test:\n');
fprintf('User    BER (correct code)    BER (wrong code)\n');
for k = 1:K
    fprintf('%4d    %17.8g    %16.8g\n', k, ...
        codeResults.correctCode.berPerUser(k), ...
        codeResults.wrongCode.berPerUser(k));
end
fprintf('Overall %17.8g    %16.8g\n', ...
    codeResults.correctCode.overallBER, ...
    codeResults.wrongCode.overallBER);

% Test 3: Common receiver chip-timing offset.
timingResults = analyze_chip_offset(compositeSignal, C, data);
fprintf('\nChip timing offset test:\n');
fprintf('Offset (chips)    Overall BER\n');
for i = 1:numel(timingResults.offsets)
    fprintf('%14d    %.8g\n', timingResults.offsets(i), ...
        timingResults.overallBER(i));
end

% Save results in a dedicated output folder.
resultsDir = fullfile(member5Dir, 'Results', ...
    'Performance_Analysis', 'Synchronization_Analysis');
if ~exist(resultsDir, 'dir')
    mkdir(resultsDir);
end

results.K = K;
results.SF = SF;
results.Nbits = Nbits;
results.baseline = baseline;
results.codeMismatch = codeResults;
results.chipTiming = timingResults;

save(fullfile(resultsDir, 'Synchronization_Analysis_Results.mat'), ...
    'results', '-v7.3');

plot_sync_performance(results, resultsDir);

fprintf('\n==============================================\n');
fprintf('SYNCHRONIZATION ANALYSIS SCRIPT COMPLETED.\n');
fprintf('Results saved to:\n%s\n', resultsDir);
fprintf('==============================================\n');

end
