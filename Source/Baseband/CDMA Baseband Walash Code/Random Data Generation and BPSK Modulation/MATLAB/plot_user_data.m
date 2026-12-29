
%% plot_user_data.m
% Visualize the binary data and BPSK symbols of all users.

clc;
close all;

%% 1. Project Parameters
K = 3;
Nbits = 1000;
seed = 1;

% Number of bits to display
numBitsToPlot = 20;

%% 2. Generate Data and BPSK Symbols
[data, bpskSymbols] = generate_user_data(K, Nbits, seed);

bitIndex = 1:numBitsToPlot;

%% 3. Create Results Folder
resultsDir = 'Results';

if ~exist(resultsDir, 'dir')
    mkdir(resultsDir);
end

%% 4. Plot Binary Data
fig1 = figure('Color', 'w', 'Name', 'Binary Data');

for user = 1:K
    subplot(K, 1, user);

    stem(bitIndex, data(user, 1:numBitsToPlot), ...
        'filled', 'LineWidth', 1.2);

    grid on;
    xlim([1 numBitsToPlot]);
    ylim([-0.2 1.2]);
    yticks([0 1]);

    xlabel('Bit Index');
    ylabel('Binary Value');
    title(sprintf('User %d - Binary Data', user));
    legend(sprintf('User %d', user), 'Location', 'best');
end

sgtitle('First 20 Bits of the Binary Data');

print(fig1, fullfile(resultsDir, 'Binary_Data.png'), '-dpng', '-r300');

%% 5. Plot BPSK Symbols
fig2 = figure('Color', 'w', 'Name', 'BPSK Symbols');

for user = 1:K
    subplot(K, 1, user);

    stem(bitIndex, bpskSymbols(user, 1:numBitsToPlot), ...
        'filled', 'LineWidth', 1.2);

    grid on;
    xlim([1 numBitsToPlot]);
    ylim([-1.3 1.3]);
    yticks([-1 1]);

    xlabel('Bit Index');
    ylabel('BPSK Symbol');
    title(sprintf('User %d - BPSK Symbols', user));
    legend(sprintf('User %d', user), 'Location', 'best');
end

sgtitle('First 20 BPSK Symbols');

print(fig2, fullfile(resultsDir, 'BPSK_Symbols.png'), '-dpng', '-r300');

%% 6. Display Completion Message
disp('Visualization completed successfully.');
disp('Figures saved in the Results folder:');
disp('1. Binary_Data.png');
disp('2. BPSK_Symbols.png');
