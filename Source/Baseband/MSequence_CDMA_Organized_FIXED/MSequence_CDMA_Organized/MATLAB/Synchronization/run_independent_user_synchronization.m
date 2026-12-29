%% Independent User Synchronization - M-Sequence CDMA
% Independent timing acquisition for 3 CDMA users.
% Compatible with the existing MSequence_Transmitter_Output.mat

clear;
clc;

% Resolve project folders independently of MATLAB's current directory.
scriptDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(scriptDir));
resultsDir = fullfile(projectRoot,'Results');
addpath(genpath(fullfile(projectRoot,'MATLAB')));
if ~exist(resultsDir,'dir'), mkdir(resultsDir); end

close all;

%% =========================================================
%  1. LOCATE TRANSMITTER OUTPUT FILE
% ==========================================================

scriptDir = fileparts(mfilename('fullpath'));

fileName = 'MSequence_Transmitter_Output.mat';

searchRoots = {pwd, scriptDir};

currentDir = scriptDir;

for i = 1:5

    if isempty(currentDir)
        break;
    end

    currentDir = fileparts(currentDir);

    searchRoots{end+1} = currentDir;

end

matFile = '';

for i = 1:numel(searchRoots)

    if isempty(searchRoots{i}) || ~isfolder(searchRoots{i})
        continue;
    end

    foundFiles = dir(fullfile( ...
        searchRoots{i}, '**', fileName));

    if ~isempty(foundFiles)

        matFile = fullfile( ...
            foundFiles(1).folder, ...
            foundFiles(1).name);

        break;

    end

end

% Manual selection if automatic search fails

if isempty(matFile)

    [file, path] = uigetfile( ...
        '*.mat', ...
        'Select MSequence Transmitter Output');

    if isequal(file,0)

        error('Transmitter output file was not selected.');

    end

    matFile = fullfile(path,file);

end

fprintf('\n[FOUND] Transmitter output:\n%s\n',matFile);

resultsDir = fileparts(matFile);


%% =========================================================
%  2. LOAD TRANSMITTER OUTPUT
% ==========================================================

D = load(matFile);

% Actual variables saved by the transmitter

required = {'spreadSignals','C','SF','Nbits'};

for q = 1:numel(required)

    if ~isfield(D,required{q})

        error('MAT file missing variable %s.',required{q});

    end

end

% Map transmitter variables to synchronization variables

spreadSignal = double(D.spreadSignals);

codeMatrix = double(D.C);

SF = double(D.SF);

numBits = double(D.Nbits);

K = size(codeMatrix,1);


fprintf('\n========================================\n');
fprintf('       TRANSMITTER DATA LOADED\n');
fprintf('========================================\n');

fprintf('Number of Users       : %d\n',K);

fprintf('Spreading Factor      : %d\n',SF);

fprintf('Number of Bits        : %d\n',numBits);

fprintf('Spread Signals Size   : %s\n', ...
    mat2str(size(spreadSignal)));

fprintf('Code Matrix Size      : %s\n', ...
    mat2str(size(codeMatrix)));


%% =========================================================
%  3. SYNCHRONIZATION PARAMETERS
% ==========================================================

actualDelays = [0 7 15];   % Actual user delays in chips

numPilotSymbols = 256;     % Known pilot symbols per user

maxDelay = 24;             % Maximum acquisition search delay


%% =========================================================
%  4. VALIDATE INPUT PARAMETERS
% ==========================================================

if K ~= 3

    error('This runner expects 3 users; found %d.',K);

end

if numBits <= numPilotSymbols

    error('Not enough bits for the selected pilot length.');

end

if size(spreadSignal,1) ~= K || ...
        size(spreadSignal,2) ~= numBits || ...
        size(spreadSignal,3) ~= SF

    error('Invalid spreadSignals dimensions.');

end

if size(codeMatrix,2) ~= SF

    error('Code matrix dimensions do not match SF.');

end

if numel(actualDelays) ~= K

    error('Number of delays must equal number of users.');

end

if any(actualDelays < 0) || any(actualDelays > maxDelay)

    error('Actual delays must be within acquisition range.');

end


%% =========================================================
%  5. BUILD KNOWN PILOT SEQUENCE
% ==========================================================

% Each user transmits known +1 BPSK pilot symbols
% at the beginning of the burst.

pilotSpread = spreadSignal;

for k = 1:K

    for b = 1:numPilotSymbols

        pilotSpread(k,b,:) = ...
            reshape(codeMatrix(k,:),1,1,SF);

    end

end

fprintf('\n[PILOT] Pilot sequences generated successfully.\n');

fprintf('Pilot symbols per user: %d\n',numPilotSymbols);


%% =========================================================
%  6. APPLY INDEPENDENT USER DELAYS
% ==========================================================

% Apply a different chip delay to each user.

[rx, delayedUsers] = ...
    apply_independent_user_delays( ...
        pilotSpread,actualDelays);

fprintf('\n[CHANNEL] Independent user delays applied.\n');

for k = 1:K

    fprintf('User %d delay = %d chips\n', ...
        k,actualDelays(k));

end


%% =========================================================
%  7. INDEPENDENT USER TIMING ACQUISITION
% ==========================================================

% Estimate the timing offset of each user independently.

[estimatedDelays,metrics,candidates] = ...
    acquire_independent_user_timing( ...
        rx,codeMatrix,maxDelay,numPilotSymbols);


%% =========================================================
%  8. CALCULATE TIMING ERROR
% ==========================================================

timingError = estimatedDelays - actualDelays;

absoluteError = abs(timingError);


%% =========================================================
%  9. DISPLAY SYNCHRONIZATION RESULTS
% ==========================================================

fprintf('\n');
fprintf('============================================\n');
fprintf('     INDEPENDENT USER TIMING ACQUISITION\n');
fprintf('============================================\n');

fprintf('Spreading Factor       : %d\n',SF);

fprintf('Pilot Symbols/User     : %d\n',numPilotSymbols);

fprintf('Maximum Search Delay   : %d chips\n',maxDelay);

fprintf('\n');

fprintf('%-10s %-15s %-15s %-15s\n', ...
    'User','Actual','Estimated','Error');

fprintf('------------------------------------------------\n');

for k = 1:K

    fprintf('%-10d %-15d %-15d %+d chips\n', ...
        k, ...
        actualDelays(k), ...
        estimatedDelays(k), ...
        timingError(k));

end

fprintf('------------------------------------------------\n');


%% =========================================================
%  10. PLOT ACQUISITION METRICS
% ==========================================================

figure( ...
    'Name','Independent User Acquisition Metrics', ...
    'Color','w');

for k = 1:K

    subplot(K,1,k);

    plot(candidates,metrics(k,:), ...
        'LineWidth',1.5);

    hold on;

    xline(actualDelays(k),'--r','Actual');

    xline(estimatedDelays(k),':k','Estimated');

    grid on;

    xlabel('Candidate Delay (chips)');

    ylabel('Acquisition Metric');

    title(sprintf('User %d Acquisition Metric',k));

end

sgtitle('Independent User Timing Acquisition');


%% =========================================================
%  11. PLOT ACTUAL VS ESTIMATED DELAYS
% ==========================================================

figure( ...
    'Name','Actual vs Estimated Timing', ...
    'Color','w');

bar([actualDelays(:),estimatedDelays(:)]);

grid on;

xlabel('User');

ylabel('Delay (chips)');

legend( ...
    'Actual Delay', ...
    'Estimated Delay', ...
    'Location','best');

title('Actual vs Estimated User Timing');


%% =========================================================
%  12. PLOT ABSOLUTE TIMING ERROR
% ==========================================================

figure( ...
    'Name','Timing Estimation Error', ...
    'Color','w');

bar(absoluteError);

grid on;

xlabel('User');

ylabel('Absolute Timing Error (chips)');

title('Timing Estimation Error per User');

xticks(1:K);


%% =========================================================
%  13. SAVE SYNCHRONIZATION RESULTS
% ==========================================================

outFile = fullfile( ...
    resultsDir, ...
    'MSequence_Independent_Synchronization_Output.mat');

save(outFile, ...
    'actualDelays', ...
    'estimatedDelays', ...
    'timingError', ...
    'absoluteError', ...
    'metrics', ...
    'candidates', ...
    'rx', ...
    'delayedUsers', ...
    'numPilotSymbols', ...
    'SF', ...
    'maxDelay');

fprintf('\n[SAVED] Synchronization results:\n%s\n',outFile);


%% =========================================================
%  14. EVALUATE SYNCHRONIZATION PERFORMANCE
% ==========================================================

fprintf('\n============================================\n');
fprintf('          FINAL EVALUATION\n');
fprintf('============================================\n');

if all(estimatedDelays(:)' == actualDelays)

    fprintf('\n[PASS] All independent user delays acquired exactly.\n');

    fprintf('[PASS] Timing estimation error = 0 chips for all users.\n');

else

    fprintf('\n[WARNING] Acquisition did not recover every delay exactly.\n');

    fprintf('Actual delays    : %s\n', ...
        mat2str(actualDelays));

    fprintf('Estimated delays : %s\n', ...
        mat2str(estimatedDelays));

    fprintf('Timing errors    : %s\n', ...
        mat2str(timingError));

    fprintf('\n');

    fprintf(['Do not proceed to BER correction yet.\n' ...
        'Inspect acquisition metrics and detector performance.\n']);

end

fprintf('\nSynchronization simulation completed.\n');

fprintf('============================================\n');
