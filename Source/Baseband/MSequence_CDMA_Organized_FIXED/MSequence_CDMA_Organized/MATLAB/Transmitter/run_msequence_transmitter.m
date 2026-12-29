%% RUN_MSEQUENCE_TRANSMITTER
% Standalone 3-user synchronous DS-CDMA transmitter using m-sequence shifts.
% Keeps the original project data generator and BPSK mapping:
% 0 -> -1, 1 -> +1.
clc; clear; close all;

% Add all project MATLAB folders before calling shared functions.
scriptDir = fileparts(mfilename('fullpath'));
matlabRoot = fileparts(scriptDir);
projectRoot = fileparts(matlabRoot);
addpath(genpath(matlabRoot));
resultsDir = fullfile(projectRoot,'Results');
if ~exist(resultsDir,'dir'), mkdir(resultsDir); end


fprintf('===============================================\n');
fprintf(' STANDALONE M-SEQUENCE CDMA TRANSMITTER\n');
fprintf('===============================================\n');

K = 3;
Nbits = 100000;
seed = 1;

% Generate three length-31 bipolar codes from cyclic shifts of mSeq1.
[C, codeInfo] = generate_msequence_user_codes();
SF = size(C,2);
assert(isequal(size(C),[K 31]), 'Unexpected code matrix dimensions.');
assert(all(ismember(C(:),[-1 1])), 'Codes must be bipolar +/-1.');

% Generate exactly the same data format and BPSK mapping as the Walsh system.
[data,bpskSymbols] = generate_user_data(K,Nbits,seed);
assert(isequal(size(data),[K Nbits]));
assert(isequal(bpskSymbols,2*data-1));

% Spread every user's symbols with its assigned m-sequence phase.
spreadSignals = spread_cdma_symbols(bpskSymbols,C);
assert(isequal(size(spreadSignals),[K Nbits SF]));

% Verify every user/symbol chip block against symbol * code.
for k=1:K
    expected = bpskSymbols(k,:).' * C(k,:);
    actual = reshape(spreadSignals(k,:,:),Nbits,SF);
    assert(isequal(actual,expected), ...
        'Spreading verification failed for user %d.',k);
end

% Serialize each user's chips in symbol order for channel handoff.
chipStream = reshape(permute(spreadSignals,[1 3 2]),K,Nbits*SF);

% Save compatible transmitter handoff variables in a separate Results folder.
outFile = fullfile(resultsDir,'MSequence_Transmitter_Output.mat');
save(outFile,'spreadSignals','chipStream','C','bpskSymbols','data', ...
    'K','SF','Nbits','seed','codeInfo','-v7');

% Plot assigned codes.
f1=figure('Name','M-sequence User Codes','Color','w');
for k=1:K
    subplot(K,1,k);
    stairs(0:SF-1,C(k,:),'LineWidth',1.3);
    ylim([-1.3 1.3]); yticks([-1 1]); grid on;
    ylabel(sprintf('User %d',k));
    title(sprintf('M-sequence code, cyclic shift = %d chips',codeInfo.userShifts(k)));
end
xlabel('Chip index');
saveas(f1,fullfile(resultsDir,'MSequence_User_Codes.png'));

% Plot first few spread chips for each user.
nShow=3;
f2=figure('Name','M-sequence Spreading','Color','w');
for k=1:K
    subplot(K,1,k);
    chips=reshape(permute(spreadSignals(k,1:nShow,:),[3 2 1]),1,[]);
    stairs(0:numel(chips)-1,chips,'LineWidth',1.2);
    ylim([-1.3 1.3]); yticks([-1 1]); grid on;
    ylabel(sprintf('User %d',k));
    title(sprintf('First %d BPSK symbols after M-sequence spreading',nShow));
end
xlabel('Chip index');
saveas(f2,fullfile(resultsDir,'MSequence_Spreading.png'));

fprintf('\n[PASS] M-sequence code matrix: %d users x %d chips\n',K,SF);
fprintf('[PASS] Data/BPSK dimensions: %d x %d\n',size(data,1),size(data,2));
fprintf('[PASS] Spread signal dimensions: %d x %d x %d\n',size(spreadSignals));
fprintf('[PASS] Each spread symbol equals BPSK symbol multiplied by user code.\n');
fprintf('[SAVED] %s\n',outFile);
fprintf('\nNOTE: This validates transmitter spreading only; it does not validate\n');
fprintf('multi-user detection, BER, or timing synchronization.\n');
