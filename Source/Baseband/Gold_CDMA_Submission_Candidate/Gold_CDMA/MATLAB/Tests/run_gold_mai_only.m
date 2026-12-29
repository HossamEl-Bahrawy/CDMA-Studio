%% RUN_GOLD_MAI_ONLY
% Stage 6: isolate Multiple Access Interference (MAI), with NO AWGN.
% Reuses the saved transmitter outputs and original team receiver functions.
% No code generation, data generation, or transmitter regeneration is done.
%
% Assumptions:
% - synchronous users and perfect chip alignment
% - ideal channel
% - AWGN disabled (noise variance = 0)
% - users 1..K active for K = 1, 2, 3
%
% Despreading output for user k:
% z_k = b_k + sum_{j~=k} b_j*rho_kj
% where rho_kj = (C_k*C_j')/SF.

clc; close all;

scriptDir = fileparts(mfilename('fullpath'));
matlabRoot = fileparts(scriptDir);
projectRoot = fileparts(matlabRoot);
addpath(genpath(matlabRoot));

resultsDir = fullfile(projectRoot,'Results');
txFile = fullfile(resultsDir,'Gold_Transmitter_Output.mat');
if ~exist(txFile,'file')
    error('Missing saved transmitter output: %s',txFile);
end

fprintf('\n====================================================\n');
fprintf(' GOLD CDMA STAGE 6: MAI-ONLY (NO AWGN)\n');
fprintf('====================================================\n');

T = load(txFile,'data','C','userChipStreams');
data = T.data;
C = T.C;
userChipStreams = T.userChipStreams;

[Kmax,Nbits] = size(data);
[codeUsers,SF] = size(C);
assert(Kmax == 3 && codeUsers == Kmax, ...
    'Expected the saved three-user Gold CDMA configuration.');
assert(isequal(size(userChipStreams),[Kmax Nbits*SF]), ...
    'Saved per-user chip stream dimensions are inconsistent.');

% Reconstruct BPSK symbols from the project's established mapping.
bpskSymbols = 2*double(data)-1;

% Confirm each stored user stream matches the corresponding BPSK/code product.
for k = 1:Kmax
    expectedStream = reshape((bpskSymbols(k,:).'*C(k,:)).',1,[]);
    assert(isequal(expectedStream,userChipStreams(k,:)), ...
        'Saved chip stream does not match data and assigned Gold code.');
end

rho = (C*C.')/SF;
fprintf('[PASS] Loaded saved TX output: %d users, %d bits/user, SF=%d.\n', ...
    Kmax,Nbits,SF);
fprintf('[PASS] Verified saved user chip streams against BPSK x Gold code.\n');
fprintf('AWGN disabled: noise variance = 0.\n');
fprintf('Normalized code correlation matrix:\n');
disp(rho);

activeUsers = [1 2 3];
BER_per_user = nan(Kmax,Kmax);
BER_overall = zeros(1,Kmax);
bitErrors = zeros(Kmax,Kmax);
maxAbsMAI = zeros(Kmax,Kmax);
minDecisionMargin = zeros(1,Kmax);
maxDecisionMargin = zeros(1,Kmax);
despreadResults = cell(1,Kmax);

for idx = 1:numel(activeUsers)
    Kactive = activeUsers(idx);

    % Ideal synchronous composite signal: sum only active users.
    x = sum(userChipStreams(1:Kactive,:),1);

    % No noise is added in this experiment.
    y = x;
    Y = reshape(y,SF,Nbits).';

    % Existing Member 5 receiver functions, unchanged.
    Z = despread_cdma_signal_new(Y,C(1:Kactive,:));
    [detectedSymbols,detectedBits] = detect_bpsk_symbols(Z);
    [berUsers,berAll,errorsUsers] = ...
        calculate_cdma_ber(detectedBits,data(1:Kactive,:));

    % MAI contribution at each detector output: z_k - b_k.
    mai = Z - bpskSymbols(1:Kactive,:);
    maxAbsMAI(1:Kactive,Kactive) = max(abs(mai),[],2);

    % Correct-symbol signed decision statistic. Positive means correct.
    signedDecision = bpskSymbols(1:Kactive,:).*Z;
    minDecisionMargin(Kactive) = min(signedDecision(:));
    maxDecisionMargin(Kactive) = max(signedDecision(:));

    BER_per_user(1:Kactive,Kactive) = berUsers;
    BER_overall(Kactive) = berAll;
    bitErrors(1:Kactive,Kactive) = errorsUsers;
    despreadResults{Kactive} = Z;

    fprintf('\nActive users = %d\n',Kactive);
    for k = 1:Kactive
        fprintf([' User %d: errors=%d/%d, BER=%.12g, ' ...
            'max |MAI|=%.6f\n'], ...
            k,errorsUsers(k),Nbits,berUsers(k),maxAbsMAI(k,Kactive));
    end
    fprintf(' Overall BER = %.12g\n',berAll);
    fprintf(' Minimum signed decision statistic = %.6f\n', ...
        minDecisionMargin(Kactive));
end

% Theoretical worst-case MAI bound from the measured pairwise correlations.
theoreticalWorstCaseMAI = zeros(1,Kmax);
theoreticalWorstCaseMargin = zeros(1,Kmax);
for Kactive = 1:Kmax
    Rsub = rho(1:Kactive,1:Kactive);
    Rsub(1:Kactive+1:end) = 0;
    theoreticalWorstCaseMAI(Kactive) = max(sum(abs(Rsub),2));
    theoreticalWorstCaseMargin(Kactive) = ...
        1 - theoreticalWorstCaseMAI(Kactive);
end

fprintf('\nTheoretical worst-case bounds from selected-code correlations:\n');
for Kactive = 1:Kmax
    fprintf(' K=%d: max MAI bound=%.6f, decision-margin lower bound=%.6f\n', ...
        Kactive,theoreticalWorstCaseMAI(Kactive), ...
        theoreticalWorstCaseMargin(Kactive));
end

% PASS gate: for this exact synchronous selected-code setup, all bits
% must be recovered with no noise. A positive theoretical margin is required.
assert(all(BER_overall == 0), ...
    'MAI-only test produced bit errors; inspect code assignment and alignment.');
assert(all(theoreticalWorstCaseMargin > 0), ...
    'The selected code set does not have a positive conservative margin.');

fprintf('\n[PASS] No bit errors for K=1, 2, or 3 in the MAI-only test.\n');
fprintf('GOLD CDMA STAGE 6 MAI-ONLY VALIDATION: PASS\n');
fprintf('Scope: synchronous, perfectly aligned, ideal channel, no AWGN.\n');
fprintf('This does not validate asynchronous timing or acquisition/tracking.\n');

maiInfo.experiment = 'MAI-only, no AWGN';
maiInfo.activeUserCases = activeUsers;
maiInfo.noiseVariance = 0;
maiInfo.synchronization = 'perfect synchronous chip alignment';
maiInfo.normalizedCodeCorrelation = rho;
maiInfo.maxAbsMAI = maxAbsMAI;
maiInfo.minimumObservedSignedDecisionStatistic = minDecisionMargin;
maiInfo.theoreticalWorstCaseMAI = theoreticalWorstCaseMAI;
maiInfo.theoreticalWorstCaseDecisionMargin = theoreticalWorstCaseMargin;
maiInfo.SF = SF;
maiInfo.bitsPerUser = Nbits;
maiInfo.receiver = ...
    'Existing team despreader, BPSK detector and BER utility, unchanged';
maiInfo.limitations = ...
    'No AWGN, timing offsets, asynchronous users, fading or tracking.';

outputFile = fullfile(resultsDir,'Gold_MAI_Only_Output.mat');
save(outputFile,'activeUsers','rho','BER_per_user','BER_overall', ...
    'bitErrors','maxAbsMAI','minDecisionMargin','maxDecisionMargin', ...
    'theoreticalWorstCaseMAI','theoreticalWorstCaseMargin', ...
    'despreadResults','maiInfo','-v7.3');

% Save a compact figure: observed BER by active-user count.
fig = figure('Color','w','Name','Gold CDMA MAI-only BER');
bar(activeUsers,BER_overall);
grid on;
xlabel('Number of active users');
ylabel('Measured BER');
title('Gold CDMA MAI-only test (no AWGN)');
ylim([0 1]);
saveas(fig,fullfile(resultsDir,'Gold_MAI_Only_BER.png'));

fprintf('[SAVED] Results/Gold_MAI_Only_Output.mat\n');
fprintf('[SAVED] Results/Gold_MAI_Only_BER.png\n');
