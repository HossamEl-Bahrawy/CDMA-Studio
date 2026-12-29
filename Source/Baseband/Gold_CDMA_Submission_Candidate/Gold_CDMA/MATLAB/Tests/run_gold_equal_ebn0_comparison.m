%% RUN_GOLD_EQUAL_EBN0_COMPARISON
% Stage 8: compare SF=7,15,31 at equal information-bit Eb/N0.
% Reuses the saved payload and existing team Gold-code / TX / RX functions.
% Does not regenerate payload data or modify original member functions.
%
% Energy convention:
% Each user's BPSK chip has amplitude +/-1 and chip duration Tc=1.
% Therefore Ec=1 and Eb=SF*Ec=SF.
% For real AWGN, sample variance sigma^2=N0/2, hence:
%   Eb/N0 = SF/(2*sigma^2)
%   sigma^2 = SF/(2*10^(EbN0_dB/10))
%
% This is an equal-Eb/N0 comparison, unlike Stage 7 which fixed
% per-user chip SNR. It is still a synchronous, perfectly aligned,
% real-AWGN simulation without timing offsets or fading.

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

T = load(txFile,'data');
data = T.data;
[K,Nbits] = size(data);
if K ~= 3
    error('This comparison expects the established 3-user project setup.');
end

mValues = [3 4 5];
SFvalues = 2.^mValues-1;
EbN0dB = [-5 0 5 10];
nCases = numel(SFvalues);
nSNR = numel(EbN0dB);

BER_noiseless = zeros(K,nCases);
BER_awgn = zeros(K,nCases,nSNR);
BER_overall = zeros(nCases,nSNR);
bitErrors = zeros(K,nCases,nSNR);
noiseVariance = zeros(nCases,nSNR);
measuredEbN0dB = zeros(nCases,nSNR);
corrMatrices = cell(1,nCases);
selectedShifts = cell(1,nCases);
familyPreferredPairStatus = false(1,nCases);
goldFamilyCorrelationValues = cell(1,nCases);
mSequenceCrossCorrelationValues = cell(1,nCases);
maxAbsSelectedRho = zeros(1,nCases);
sequenceInfo = cell(1,nCases);

rng(82108,'twister');

fprintf('\n====================================================\n');
fprintf(' GOLD CDMA STAGE 8: EQUAL Eb/N0 COMPARISON\n');
fprintf('====================================================\n');
fprintf('[PASS] Loaded saved payload: %d users x %d bits.\n',K,Nbits);
fprintf('SF cases: 7, 15, 31.\n');
fprintf('Eb/N0 points (dB): '); fprintf('%g ',EbN0dB); fprintf('\n');
fprintf('Energy convention: unit-amplitude BPSK chips, Ec=1, Eb=SF.\n');
fprintf('Real AWGN variance: sigma^2=N0/2=SF/(2*10^(EbN0_dB/10)).\n');
fprintf('This is NOT the Stage 7 fixed-chip-SNR experiment.\n');

bpsk = 2*double(data)-1;

for c = 1:nCases
    m = mValues(c);
    SF = SFvalues(c);
    [mSeq1,mSeq2,info] = generate_m_sequences_for_sf(m);
    sequenceInfo{c} = info;

    % Measure M-sequence-pair periodic cross-correlation.
    b1 = 1-2*mSeq1;
    b2 = 1-2*mSeq2;
    mCross = zeros(1,SF);
    for tau = 0:SF-1
        mCross(tau+1) = sum(b1.*circshift(b2,[0 tau]));
    end
    mSequenceCrossCorrelationValues{c} = unique(mCross);

    % Evaluate periodic cross-correlations over the XOR-generated family.
    allGold = zeros(SF,SF);
    for s = 0:SF-1
        [~,allGold(s+1,:)] = generate_gold_code(mSeq1,mSeq2,s);
    end
    if size(unique(allGold,'rows'),1) ~= SF
        error('Duplicate XOR sequences detected for SF=%d.',SF);
    end

    pairVals = [];
    for i = 1:SF
        for j = i+1:SF
            for tau = 0:SF-1
                pairVals(end+1) = sum(allGold(i,:).* ...
                    circshift(allGold(j,:),[0 tau])); %#ok<SAGROW>
            end
        end
    end
    goldFamilyCorrelationValues{c} = unique(pairVals);

    % Preserve the selected user-shift policy from Stage 7.
    shifts = unique([0 round(5*SF/31) round(12*SF/31)],'stable');
    if numel(shifts) ~= K
        error('Could not select three distinct codes at SF=%d.',SF);
    end
    selectedShifts{c} = shifts;

    C = zeros(K,SF);
    for u = 1:K
        [~,C(u,:)] = generate_gold_code(mSeq1,mSeq2,shifts(u));
    end
    R = (C*C.')/SF;
    corrMatrices{c} = R;
    off = R-eye(K);
    maxAbsSelectedRho(c) = max(abs(off(:)));

    % Validate preferred-pair family behavior where expected.
    if m == 3
        expected = [-5 -1 3];
        familyPreferredPairStatus(c) = ...
            isequal(goldFamilyCorrelationValues{c}(:).',expected) && ...
            isequal(mSequenceCrossCorrelationValues{c}(:).',expected);
    elseif m == 5
        expected = [-9 -1 7];
        familyPreferredPairStatus(c) = ...
            isequal(goldFamilyCorrelationValues{c}(:).',expected) && ...
            isequal(mSequenceCrossCorrelationValues{c}(:).',expected);
    else
        familyPreferredPairStatus(c) = false;
    end

    fprintf('\n----------------------------------------------------\n');
    fprintf('m=%d, SF=%d, polynomial=%s, q=%d\n', ...
        m,SF,info.primitivePolynomial,info.decimationFactor);
    fprintf('Selected cyclic shifts: '); fprintf('%d ',shifts); fprintf('\n');
    fprintf('Selected normalized correlation matrix:\n');
    disp(R);
    fprintf('Maximum selected |rho| = %.6f\n',maxAbsSelectedRho(c));
    fprintf('M-sequence pair periodic cross-correlation values: ');
    fprintf('%g ',mSequenceCrossCorrelationValues{c}); fprintf('\n');
    fprintf('XOR-family periodic cross-correlation values: ');
    fprintf('%g ',goldFamilyCorrelationValues{c}); fprintf('\n');
    if familyPreferredPairStatus(c)
        fprintf('[PASS] Preferred-pair Gold behavior verified.\n');
    else
        fprintf('[WARNING] SF=15 remains exploratory; not a conventional preferred-pair family.\n');
    end

    [~,~,composite] = spread_gold_symbols(bpsk,C);

    % Perfectly synchronized noiseless baseline.
    Y0 = reshape(composite,SF,Nbits).';
    Z0 = despread_cdma_signal_new(Y0,C);
    [~,bits0] = detect_bpsk_symbols(Z0);
    [BER_noiseless(:,c),~,~] = calculate_cdma_ber(bits0,data);
    fprintf('Noiseless BER per user: ');
    fprintf('%g ',BER_noiseless(:,c)); fprintf('\n');

    % Equal Eb/N0: same information-bit energy-to-noise ratio for every SF.
    for si = 1:nSNR
        gammaB = 10^(EbN0dB(si)/10);
        noiseVariance(c,si) = SF/(2*gammaB);
        noise = sqrt(noiseVariance(c,si))*randn(size(composite));
        received = composite + noise;

        % Empirical per-user Eb/N0 estimate. Since each user's chip power
        % is one, Eb=SF; estimate N0 as twice the measured real-noise variance.
        measuredNoiseVariance = mean(noise.^2);
        measuredEbN0dB(c,si) = 10*log10(SF/(2*measuredNoiseVariance));

        Y = reshape(received,SF,Nbits).';
        Z = despread_cdma_signal_new(Y,C);
        [~,bitsHat] = detect_bpsk_symbols(Z);
        [berUsers,berAll,errUsers] = calculate_cdma_ber(bitsHat,data);

        BER_awgn(:,c,si) = berUsers;
        BER_overall(c,si) = berAll;
        bitErrors(:,c,si) = errUsers;
    end

    fprintf('Target Eb/N0 (dB): '); fprintf('%g ',EbN0dB); fprintf('\n');
    fprintf('Measured Eb/N0 (dB): '); fprintf('%.2f ',measuredEbN0dB(c,:)); fprintf('\n');
    fprintf('Noise variance: '); fprintf('%.6g ',noiseVariance(c,:)); fprintf('\n');
    fprintf('Overall BER: '); fprintf('%g ',BER_overall(c,:)); fprintf('\n');
end

%% Plot BER comparison
berFloor = 1/(K*Nbits);
fig1 = figure('Color','w','Name','Gold Equal EbN0 BER');
hold on; set(gca,'YScale','log');
for c = 1:nCases
    semilogy(EbN0dB,max(BER_overall(c,:),berFloor),'-o', ...
        'LineWidth',1.5,'MarkerSize',6);
end
grid on;
xlabel('E_b/N_0 (dB)');
ylabel('Overall BER');
title('Gold CDMA comparison at equal E_b/N_0');
legend('SF=7 (m=3)','SF=15 (m=4, exploratory pair)', ...
    'SF=31 (m=5)','Location','southwest');
ylim([berFloor 1]);
saveas(fig1,fullfile(resultsDir,'Gold_Equal_EbN0_BER.png'));

%% Plot the theoretical noise variance used for each SF
fig2 = figure('Color','w','Name','Equal EbN0 Noise Variance');
plot(EbN0dB,noiseVariance,'-o','LineWidth',1.5,'MarkerSize',6);
grid on;
xlabel('E_b/N_0 (dB)');
ylabel('Real AWGN sample variance, \sigma^2=N_0/2');
title('Required chip-noise variance for equal E_b/N_0');
legend('SF=7','SF=15','SF=31','Location','northeast');
saveas(fig2,fullfile(resultsDir,'Gold_Equal_EbN0_NoiseVariance.png'));

ebInfo.energyConvention = ...
    'Unit-amplitude BPSK chips, Tc=1, Ec=1, Eb=SF*Ec=SF';
ebInfo.realAWGNConvention = 'sigma^2=N0/2';
ebInfo.formula = 'Eb/N0 = SF/(2*sigma^2)';
ebInfo.noiseVarianceFormula = 'sigma^2 = SF/(2*10^(EbN0_dB/10))';
ebInfo.EbN0dB = EbN0dB;
ebInfo.measuredEbN0dB = measuredEbN0dB;
ebInfo.noiseVariance = noiseVariance;
ebInfo.SFvalues = SFvalues;
ebInfo.mValues = mValues;
ebInfo.users = K;
ebInfo.bitsPerUser = Nbits;
ebInfo.selectedShifts = selectedShifts;
ebInfo.selectedCodeCorrelationMatrices = corrMatrices;
ebInfo.maxAbsSelectedNormalizedCrossCorrelation = maxAbsSelectedRho;
ebInfo.mSequenceCrossCorrelationValues = mSequenceCrossCorrelationValues;
ebInfo.goldFamilyCorrelationValues = goldFamilyCorrelationValues;
ebInfo.preferredPairGoldFamilyValidated = familyPreferredPairStatus;
ebInfo.sequenceInfo = sequenceInfo;
ebInfo.channel = 'Synchronous, perfectly chip-aligned, real AWGN';
ebInfo.receiver = 'Existing team despreader, BPSK detector and BER utility, unchanged';
ebInfo.limitations = ...
    'No timing offsets, acquisition/tracking, fading, pulse shaping or channel estimation.';
ebInfo.comparisonNote = ...
    'At fixed Eb/N0, chip-noise variance scales with SF; unlike Stage 7 fixed per-user chip SNR.';

save(fullfile(resultsDir,'Gold_Equal_EbN0_Comparison_Output.mat'), ...
    'mValues','SFvalues','EbN0dB','BER_noiseless','BER_awgn', ...
    'BER_overall','bitErrors','noiseVariance','measuredEbN0dB', ...
    'corrMatrices','selectedShifts','familyPreferredPairStatus', ...
    'goldFamilyCorrelationValues','mSequenceCrossCorrelationValues', ...
    'maxAbsSelectedRho','ebInfo','-v7.3');

fprintf('\n====================================================\n');
fprintf('GOLD CDMA STAGE 8 EXECUTION COMPLETE\n');
fprintf('Check measured Eb/N0 values and BER trends before validation.\n');
fprintf('SF=15 remains an exploratory XOR family, not a conventional preferred-pair Gold family.\n');
fprintf('[SAVED] Results/Gold_Equal_EbN0_Comparison_Output.mat\n');
fprintf('[SAVED] Results/Gold_Equal_EbN0_BER.png\n');
fprintf('[SAVED] Results/Gold_Equal_EbN0_NoiseVariance.png\n');
