%% RUN_GOLD_SF_COMPARISON
% Stage 7: compare Gold-code-derived systems at SF = 7, 15, 31.
% Uses the saved binary payload from Stage 2 and original team Gold-code,
% spreading, despreading, BPSK detector, and BER functions.
%
% IMPORTANT ENGINEERING QUALIFICATION:
% SF=7 (m=3) and SF=31 (m=5) are checked for preferred-pair Gold behavior.
% SF=15 (m=4) is included as an exploratory XOR-of-two-m-sequences case.
% The selected m=4 pair does not yield the same preferred-pair Gold-family
% correlation property; the script reports this rather than silently
% calling it a validated conventional Gold family.
%
% SNR definition: per-user chip SNR = 10*log10(1/noiseVariance), since
% each individual BPSK chip has unit power. This is not Eb/N0.

clc; close all;

scriptDir = fileparts(mfilename('fullpath'));
matlabRoot = fileparts(scriptDir);
projectRoot = fileparts(matlabRoot);
addpath(genpath(matlabRoot));

resultsDir = fullfile(projectRoot,'Results');
txFile = fullfile(resultsDir,'Gold_Transmitter_Output.mat');
if ~exist(txFile,'file')
    error('Missing saved Stage 2 payload: %s',txFile);
end

T = load(txFile,'data');
data = T.data;
[K,Nbits] = size(data);
if K ~= 3
    error('SF comparison is configured for the established 3-user system.');
end

mValues = [3 4 5];
SFvalues = 2.^mValues-1;
SNRdB = [-5 0 5 10];
numCases = numel(mValues);
numSNR = numel(SNRdB);

BER_noiseless = zeros(K,numCases);
BER_awgn = zeros(K,numCases,numSNR);
BER_awgn_overall = zeros(numCases,numSNR);
bitErrors_awgn = zeros(K,numCases,numSNR);
corrMatrices = cell(1,numCases);
goldCorrValues = cell(1,numCases);
mSeqCrossCorrValues = cell(1,numCases);
selectedShifts = cell(1,numCases);
familyPreferredPairStatus = false(1,numCases);
maxAbsNormalizedCrossCorr = zeros(1,numCases);
maxAbsPeriodicGoldCrossCorr = zeros(1,numCases);
sequenceInfo = cell(1,numCases);

rng(7315,'twister');

fprintf('\n====================================================\n');
fprintf(' GOLD CDMA STAGE 7: SPREADING FACTOR COMPARISON\n');
fprintf('====================================================\n');
fprintf('[PASS] Loaded saved payload: %d users x %d bits.\n',K,Nbits);
fprintf('SF cases: 7, 15, 31 (m = 3, 4, 5).\n');
fprintf('AWGN SNR definition: per-user chip SNR, not Eb/N0.\n');

for c = 1:numCases
    m = mValues(c);
    SF = SFvalues(c);

    [mSeq1,mSeq2,info] = generate_m_sequences_for_sf(m);
    sequenceInfo{c} = info;
    b1 = 1-2*mSeq1;
    b2 = 1-2*mSeq2;

    % Periodic cross-correlation of the preferred-pair candidates.
    mCross = zeros(1,SF);
    for tau = 0:SF-1
        mCross(tau+1) = sum(b1.*circshift(b2,[0 tau]));
    end
    mSeqCrossCorrValues{c} = unique(mCross);

    % Generate all 2^m-1 XOR sequences using Jihad's unchanged function.
    allGold = zeros(SF,SF);
    for s = 0:SF-1
        [~,allGold(s+1,:)] = generate_gold_code(mSeq1,mSeq2,s);
    end
    if size(unique(allGold,'rows'),1) ~= SF
        error('Duplicate XOR sequences detected for m=%d.',m);
    end

    % Evaluate all pairwise periodic correlations across the XOR subset.
    pairVals = [];
    for i = 1:SF
        for j = i+1:SF
            for tau = 0:SF-1
                pairVals(end+1) = sum(allGold(i,:).* ...
                    circshift(allGold(j,:),[0 tau])); %#ok<SAGROW>
            end
        end
    end
    goldCorrValues{c} = unique(pairVals);
    maxAbsPeriodicGoldCrossCorr(c) = max(abs(pairVals))/SF;

    % Keep the established relative shift proportions, with SF=31 exactly
    % preserving the project's original [0 5 12] user assignments.
    shifts = unique([0 round(5*SF/31) round(12*SF/31)],'stable');
    if numel(shifts) ~= K
        error('Could not form three distinct cyclic shifts for SF=%d.',SF);
    end
    selectedShifts{c} = shifts;

    C = zeros(K,SF);
    for u = 1:K
        [~,C(u,:)] = generate_gold_code(mSeq1,mSeq2,shifts(u));
    end
    R = (C*C.')/SF;
    corrMatrices{c} = R;
    off = R-eye(K);
    maxAbsNormalizedCrossCorr(c) = max(abs(off(:)));

    % Preferred-pair family classification based on measured periodic
    % cross-correlation values for the generated XOR subset.
    if m == 3
        expected = [-5 -1 3];
        familyPreferredPairStatus(c) = ...
            isequal(goldCorrValues{c}(:).',expected) && ...
            isequal(mSeqCrossCorrValues{c}(:).',expected);
    elseif m == 5
        expected = [-9 -1 7];
        familyPreferredPairStatus(c) = ...
            isequal(goldCorrValues{c}(:).',expected) && ...
            isequal(mSeqCrossCorrValues{c}(:).',expected);
    else
        familyPreferredPairStatus(c) = false;
    end

    fprintf('\n----------------------------------------------------\n');
    fprintf('m=%d, SF=%d, polynomial: %s, q=%d\n', ...
        m,SF,info.primitivePolynomial,info.decimationFactor);
    fprintf('M-sequence pair periodic cross-correlation values: ');
    fprintf('%g ',mSeqCrossCorrValues{c}); fprintf('\n');
    fprintf('XOR-family periodic cross-correlation values: ');
    fprintf('%g ',goldCorrValues{c}); fprintf('\n');
    fprintf('Selected user shifts: '); fprintf('%d ',shifts); fprintf('\n');
    fprintf('Selected normalized correlation matrix:\n');
    disp(R);
    fprintf('Maximum selected |rho| = %.6f\n',maxAbsNormalizedCrossCorr(c));
    if familyPreferredPairStatus(c)
        fprintf('[PASS] Preferred-pair Gold correlation behavior verified.\n');
    else
        fprintf(['[WARNING] SF=%d does not pass the conventional preferred-pair ' ...
            'Gold-family correlation check in this construction.\n'],SF);
    end

    % Build synchronous user chip streams using the existing team spreader.
    bpsk = 2*double(data)-1;
    [~,userStreams,composite] = spread_gold_symbols(bpsk,C);

    % Noiseless round-trip.
    Y0 = reshape(composite,SF,Nbits).';
    Z0 = despread_cdma_signal_new(Y0,C);
    [~,bits0] = detect_bpsk_symbols(Z0);
    [ber0,~,~] = calculate_cdma_ber(bits0,data);
    BER_noiseless(:,c) = ber0;

    % AWGN comparison. Same per-user chip noise variance for each SF
    % at a given SNR. Spreading gain therefore appears naturally after
    % despreading as SF changes.
    for si = 1:numSNR
        noiseVariance = 1/10^(SNRdB(si)/10);
        noise = sqrt(noiseVariance)*randn(size(composite));
        received = composite + noise;
        Y = reshape(received,SF,Nbits).';
        Z = despread_cdma_signal_new(Y,C);
        [~,bitsHat] = detect_bpsk_symbols(Z);
        [berUsers,berAll,errUsers] = calculate_cdma_ber(bitsHat,data);
        BER_awgn(:,c,si) = berUsers;
        BER_awgn_overall(c,si) = berAll;
        bitErrors_awgn(:,c,si) = errUsers;
    end

    fprintf('Noiseless BER per user: ');
    fprintf('%g ',BER_noiseless(:,c)); fprintf('\n');
    fprintf('AWGN overall BER: ');
    fprintf('%g ',BER_awgn_overall(c,:)); fprintf('\n');
end

%% Plots
floorBER = 1/(K*Nbits);
fig1 = figure('Color','w','Name','Gold SF Correlation');
bar(SFvalues,maxAbsNormalizedCrossCorr);
grid on;
xlabel('Spreading Factor (SF)');
ylabel('Maximum selected |normalized cross-correlation|');
title('Gold-code selected-user correlation versus SF');
saveas(fig1,fullfile(resultsDir,'Gold_SF_Correlation_Comparison.png'));

fig2 = figure('Color','w','Name','Gold SF BER');
hold on; set(gca,'YScale','log');
for c = 1:numCases
    semilogy(SNRdB,max(BER_awgn_overall(c,:),floorBER),'-o', ...
        'LineWidth',1.5,'MarkerSize',6);
end
grid on;
xlabel('Per-user chip SNR (dB)');
ylabel('Overall BER');
title('Gold CDMA BER comparison for SF = 7, 15, 31');
legend('SF=7 (m=3)','SF=15 (m=4, exploratory pair)', ...
    'SF=31 (m=5)','Location','southwest');
ylim([floorBER 1]);
saveas(fig2,fullfile(resultsDir,'Gold_SF_BER_Comparison.png'));

sfInfo.mValues = mValues;
sfInfo.SFvalues = SFvalues;
sfInfo.SNRdB = SNRdB;
sfInfo.SNRdefinition = ...
    'Per-user chip SNR = 10*log10(1/noiseVariance); not Eb/N0';
sfInfo.users = K;
sfInfo.bitsPerUser = Nbits;
sfInfo.sequenceInfo = sequenceInfo;
sfInfo.selectedShifts = selectedShifts;
sfInfo.mSequenceCrossCorrelationValues = mSeqCrossCorrValues;
sfInfo.goldXORFamilyCrossCorrelationValues = goldCorrValues;
sfInfo.selectedCodeCorrelationMatrices = corrMatrices;
sfInfo.maxAbsSelectedNormalizedCrossCorrelation = maxAbsNormalizedCrossCorr;
sfInfo.maxAbsPeriodicGoldCrossCorrelationNormalized = ...
    maxAbsPeriodicGoldCrossCorr;
sfInfo.preferredPairGoldFamilyValidated = familyPreferredPairStatus;
sfInfo.importantQualification = [ ...
    'SF=15 (m=4) is exploratory only for this q=7 XOR construction. ' ...
    'Its measured XOR-family periodic cross-correlation set does not ' ...
    'match the conventional preferred-pair Gold-family set. Do not ' ...
    'present SF=15 as a validated conventional Gold family.'];
sfInfo.channel = 'synchronous, perfectly aligned, real AWGN';
sfInfo.noiseVarianceRule = '1/10^(SNR_dB/10), fixed per-user chip power';

save(fullfile(resultsDir,'Gold_SF_Comparison_Output.mat'), ...
    'mValues','SFvalues','SNRdB','BER_noiseless','BER_awgn', ...
    'BER_awgn_overall','bitErrors_awgn','corrMatrices','goldCorrValues', ...
    'mSeqCrossCorrValues','selectedShifts','familyPreferredPairStatus', ...
    'maxAbsNormalizedCrossCorr','maxAbsPeriodicGoldCrossCorr','sfInfo','-v7.3');

fprintf('\n====================================================\n');
fprintf('GOLD SF COMPARISON EXECUTION COMPLETE\n');
fprintf('Noiseless BER must be zero for all tested SFs; inspect results.\n');
fprintf('SF=15 is exploratory and is NOT certified as a preferred-pair Gold family.\n');
fprintf('[SAVED] Results/Gold_SF_Comparison_Output.mat\n');
fprintf('[SAVED] Results/Gold_SF_Correlation_Comparison.png\n');
fprintf('[SAVED] Results/Gold_SF_BER_Comparison.png\n');
