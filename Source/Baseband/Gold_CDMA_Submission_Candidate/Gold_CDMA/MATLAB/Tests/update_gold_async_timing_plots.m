function update_gold_async_timing_plots(projectRoot)
% UPDATE_GOLD_ASYNC_TIMING_PLOTS
% Regenerates Stage 9 plots from saved results without rerunning simulation.

if nargin < 1 || isempty(projectRoot)
    thisFile = mfilename('fullpath');
    testsDir = fileparts(thisFile);
    matlabDir = fileparts(testsDir);
    projectRoot = fileparts(matlabDir);
end

resultsDir = fullfile(projectRoot,'Results');
matFile = fullfile(resultsDir,'Gold_Async_Timing_Output.mat');
if ~exist(matFile,'file')
    error('Missing Stage 9 results: %s. Run Stage 9 first.',matFile);
end

S = load(matFile,'scenarioNames','EbN0dB','BER_overall', ...
    'validBitsPerUser','decisionMarginNoiseless');

% BER: use a half-bit resolution floor only to display measured zero BER
% on a logarithmic axis. This does NOT change the saved BER values.
K = size(S.validBitsPerUser,1);
minBits = min(S.validBitsPerUser(:));
berFloor = 0.5/(K*minBits);
berForPlot = max(S.BER_overall,berFloor);

f1 = figure('Color','w','Name','Gold Async Timing BER - corrected');
semilogy(S.EbN0dB,berForPlot(1,:),'-o','LineWidth',1.7,'MarkerSize',7);
hold on;
semilogy(S.EbN0dB,berForPlot(2,:),'-s','LineWidth',1.7,'MarkerSize',7);
grid on;
set(gca,'YScale','log');
xlabel('E_b/N_0 (dB)');
ylabel('Overall BER (log scale)');
title('Gold CDMA: synchronous versus asynchronous timing');
legend('Synchronous [0 0 0] chips','Asynchronous [0 7 15] chips', ...
    'Location','southwest');
ylim([berFloor 1]);
yticks(10.^(-6:0));
saveas(f1,fullfile(resultsDir,'Gold_Async_Timing_BER.png'));

% The old noiseless-BER bar chart was blank because all BER values were 0.
% Replace it with the measured minimum signed decision statistic (margin),
% which is informative and strictly positive for the tested users.
f2 = figure('Color','w','Name','Gold Async Decision Margin');
bar(S.decisionMarginNoiseless); % rows: users, columns: scenarios
grid on;
set(gca,'XTick',1:K,'XTickLabel',arrayfun(@(x)sprintf('User %d',x),1:K, ...
    'UniformOutput',false));
xlabel('Desired user');
ylabel('Minimum signed decision statistic');
title('Noiseless decision margin: synchronous versus asynchronous');
legend('Synchronous [0 0 0] chips','Asynchronous [0 7 15] chips', ...
    'Location','northeast');
ylim([0 1.05]);
saveas(f2,fullfile(resultsDir,'Gold_Async_Noiseless_BER.png'));

fprintf('[UPDATED] Stage 9 BER plot (logarithmic y-axis).\n');
fprintf('[UPDATED] Stage 9 noiseless plot now shows decision margin, not zero-height BER bars.\n');
fprintf('Saved updated Stage 9 figures in Results folder.\n');
end
