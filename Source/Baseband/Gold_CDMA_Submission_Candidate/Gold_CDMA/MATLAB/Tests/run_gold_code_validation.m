%% RUN_GOLD_CODE_VALIDATION
% Stage 1: Generate and validate the project's degree-5 Gold-code set.
% Uses Shahd's generate_m_sequences.m and Jihad's generate_gold_code.m.
clc; clear; close all;

scriptDir = fileparts(mfilename('fullpath'));
matlabRoot = fileparts(scriptDir);
projectRoot = fileparts(matlabRoot);
addpath(genpath(matlabRoot));
resultsDir = fullfile(projectRoot,'Results');
if ~exist(resultsDir,'dir'), mkdir(resultsDir); end

fprintf('\n====================================================\n');
fprintf(' GOLD SEQUENCE GENERATION AND CORRELATION VALIDATION\n');
fprintf('====================================================\n');

%% 1. Generate the preferred pair using Shahd's function
[mSeq1,mSeq2,info] = generate_m_sequences();
N = info.period;

assert(N == 31, 'Unexpected sequence period.');
assert(all(ismember(mSeq1,[0 1])) && all(ismember(mSeq2,[0 1])));

fprintf('Degree m              : %d\n',info.degree);
fprintf('Primitive polynomial  : %s\n',info.primitivePolynomial);
fprintf('Decimation factor q   : %d\n',info.decimationFactor);
fprintf('Sequence period N     : %d\n',N);

%% 2. Verify M-sequence periodic auto-correlation
m1 = 1 - 2*double(mSeq1);
m2 = 1 - 2*double(mSeq2);

autoCorr = zeros(1,N);
crossCorrM = zeros(1,N);
for tau = 0:N-1
    autoCorr(tau+1) = sum(m1 .* circshift(m1,[0 tau]));
    crossCorrM(tau+1) = sum(m1 .* circshift(m2,[0 tau]));
end

assert(autoCorr(1) == N);
assert(all(autoCorr(2:end) == -1));
expectedPreferredValues = [-9 -1 7];
assert(isequal(unique(crossCorrM),expectedPreferredValues), ...
    'The selected pair did not produce the expected preferred-pair cross-correlation values.');

fprintf('\n[PASS] mSeq1 periodic autocorrelation: N at zero shift, -1 otherwise.\n');
fprintf('[PASS] Preferred-pair cross-correlation values: {-9, -1, 7}.\n');

%% 3. Generate all 31 XOR cyclic-shift Gold sequences using Jihad's function
goldBinary = zeros(N,N);
goldBipolar = zeros(N,N);
for shift = 0:N-1
    [gBits,gBipolar] = generate_gold_code(mSeq1,mSeq2,shift);
    goldBinary(shift+1,:) = gBits;
    goldBipolar(shift+1,:) = gBipolar;
end

assert(size(unique(goldBinary,'rows'),1) == N, ...
    'Some generated XOR sequences are duplicates.');
assert(all(ismember(goldBinary(:),[0 1])));
assert(all(ismember(goldBipolar(:),[-1 1])));
assert(isequal(goldBipolar,1-2*goldBinary));

fprintf('[PASS] Generated %d distinct XOR sequences, each %d chips long.\n',N,N);
fprintf('[PASS] Binary and bipolar representations are consistent.\n');

%% 4. Periodic cross-correlation between the generated Gold sequences
% Each row is one Gold sequence. For every pair, evaluate all cyclic lags.
pairwiseValues = [];
for i = 1:N
    for j = i+1:N
        for tau = 0:N-1
            r = sum(goldBipolar(i,:) .* circshift(goldBipolar(j,:),[0 tau]));
            pairwiseValues(end+1) = r; %#ok<SAGROW>
        end
    end
end
goldCrossCorrValues = unique(pairwiseValues);
fprintf('\nObserved periodic cross-correlation values among generated codes:\n');
disp(goldCrossCorrValues);

% This assertion validates the expected three-valued correlation property
% for this chosen degree-5 preferred pair and the generated XOR subset.
assert(isequal(goldCrossCorrValues(:).',[-9 -1 7]), ...
    'Unexpected Gold-family cross-correlation values for this selected pair.');

fprintf('[PASS] Generated Gold-code subset has the expected three-valued periodic cross-correlation.\n');

%% 5. Select three user codes for the next transmitter integration stage
% Keep the project's established shift assignments for consistency.
userShifts = [0 5 12];
Cbits = zeros(3,N);
C = zeros(3,N);
for k = 1:3
    [Cbits(k,:),C(k,:)] = generate_gold_code(mSeq1,mSeq2,userShifts(k));
end

normalizedCorrelation = (C*C.')/N;

fprintf('\nSelected user cyclic shifts: ');
fprintf('%d ',userShifts);
fprintf('\nNormalized user-code correlation matrix:\n');
disp(normalizedCorrelation);

%% 6. Plots
fig1 = figure('Color','w','Name','Gold Code User Sequences');
for k = 1:3
    subplot(3,1,k);
    stairs(0:N-1,C(k,:),'LineWidth',1.3);
    grid on; ylim([-1.2 1.2]); yticks([-1 1]);
    xlabel('Chip index');
    ylabel(sprintf('User %d',k));
    title(sprintf('Gold code, cyclic shift = %d',userShifts(k)));
end
sgtitle('Three selected Gold user codes');
saveas(fig1,fullfile(resultsDir,'Gold_User_Codes.png'));

fig2 = figure('Color','w','Name','Gold Code Correlation');
stem(0:N-1,crossCorrM,'filled','LineWidth',1.1);
grid on;
xlabel('Relative cyclic shift (chips)');
ylabel('Periodic cross-correlation');
title('Preferred-pair M-sequence cross-correlation');
saveas(fig2,fullfile(resultsDir,'Preferred_Pair_Cross_Correlation.png'));

fig3 = figure('Color','w','Name','Gold User Correlation Matrix');
imagesc(normalizedCorrelation);
axis equal tight; colorbar;
xlabel('User index'); ylabel('User index');
title('Normalized correlation of selected Gold user codes');
xticks(1:3); yticks(1:3);
saveas(fig3,fullfile(resultsDir,'Gold_User_Correlation_Matrix.png'));

%% 7. Save reusable outputs for transmitter/receiver integration
goldInfo = info;
goldInfo.goldConstruction = 'mSeq1 XOR circshift(mSeq2, shift)';
goldInfo.userShifts = userShifts;
goldInfo.numberOfGeneratedXORSequences = N;
goldInfo.note = ['This generated 31-code XOR subset is not the complete ' ...
    '33-member Gold family (which also includes the two preferred-pair m-sequences).'];

save(fullfile(resultsDir,'Gold_Code_Validation_Output.mat'), ...
    'mSeq1','mSeq2','goldBinary','goldBipolar','Cbits','C', ...
    'userShifts','normalizedCorrelation','autoCorr','crossCorrM', ...
    'goldCrossCorrValues','goldInfo');

fprintf('\n[SAVED] Results/Gold_Code_Validation_Output.mat\n');
fprintf('[SAVED] Three correlation/sequence figures in Results.\n');
fprintf('\nSTAGE 1 GOLD CODE GENERATION AND VALIDATION: PASS\n');
fprintf('Note: no data spreading, channel, receiver, or timing acquisition is tested yet.\n');
