function plot_spreading_process(bpskSymbols, C, spreadSignals, resultsDir)
% PLOT_SPREADING_PROCESS  Report figures for the DS-CDMA spreading stage.
%
%   plot_spreading_process(bpskSymbols, C, spreadSignals, resultsDir)
%   plot_spreading_process()            % demo mode (see below)
%
%   Figure 1  BPSK_Input.png      first 10 BPSK symbols of every user
%   Figure 2  Walsh_Codes.png     the Walsh code (8 chips) of every user
%   Figure 3  Spread_Signals.png  first 3 symbols of every user after
%                                 spreading (3 x 8 = 24 chips per user)
%
%   Called with no inputs, the function builds the inputs itself from the
%   integrated chain: Member 1 generate_walsh_codes(8,3) and Member 2
%   generate_user_data(3,1000,1), then spreads them. If a member's folder
%   is not found, it falls back to the H8 rows / a fixed +/-1 pattern and
%   prints a warning.
%
%   The signal is discrete-time: each chip is drawn as one sample (stem).
%   No pulse shaping or physical time axis is implied.

    nSymPlot = 10;      % symbols shown in Figure 1
    nSpread  = 3;       % symbols shown in Figure 3

    %% Inputs (demo mode if none given)
    if nargin == 0
        K = 3; SF = 8; Nbits = 1000; seed = 1;
        [hasMember1, hasMember2] = add_project_paths();
        if hasMember1
            [~, C, ~] = generate_walsh_codes(SF, K);
        else
            warning('Member 1 folder not found: using hard-coded H8 rows 1-3.');
            C = [1  1  1  1  1  1  1  1;
                 1 -1  1 -1  1 -1  1 -1;
                 1  1 -1 -1  1  1 -1 -1];
        end
        if hasMember2
            [~, bpskSymbols] = generate_user_data(K, Nbits, seed);
        else
            warning('Member 2 folder not found: using a fixed placeholder pattern.');
            bpskSymbols = [ 1 -1  1  1 -1 -1  1 -1  1  1;
                           -1  1  1 -1  1 -1 -1  1  1 -1;
                            1  1 -1  1 -1  1 -1 -1  1  1];
        end
        spreadSignals = spread_cdma_symbols(bpskSymbols, C);
    elseif nargin < 3
        error('plot_spreading_process:inputs', ...
              'Call with no inputs, or with (bpskSymbols, C, spreadSignals[, resultsDir]).');
    end
    if nargin < 4
        here = fileparts(mfilename('fullpath'));
        resultsDir = fullfile(here, '..', 'Results');
    end
    if ~exist(resultsDir, 'dir')
        mkdir(resultsDir);
    end

    [K, Nbits] = size(bpskSymbols);
    SF = size(C, 2);
    nSymPlot = min(nSymPlot, Nbits);
    nSpread  = min(nSpread,  Nbits);

    colors = [0.00 0.30 0.60;      % user 1 - blue
              0.80 0.33 0.10;      % user 2 - orange
              0.20 0.55 0.25];     % user 3 - green
    colors = colors(mod(0:K-1, 3) + 1, :);

    %% Figure 1 - BPSK input symbols
    f1 = figure('Name', 'BPSK Input', 'Color', 'w', 'Position', [100 100 900 600]);
    for k = 1:K
        subplot(K, 1, k);
        stem(1:nSymPlot, bpskSymbols(k, 1:nSymPlot), 'filled', 'MarkerFaceColor', colors(k, :), 'MarkerEdgeColor', colors(k, :), ...
             'Color', colors(k, :), 'LineWidth', 1.5, 'MarkerSize', 6);
        hold on; plot([0.5 nSymPlot+0.5], [0 0], 'k-', 'LineWidth', 0.5); hold off;
        style_axes([0.5 nSymPlot+0.5], 1:nSymPlot);
        ylabel(sprintf('b_%d[n]', k));
        title(sprintf('User %d - BPSK symbols', k));
        legend(sprintf('User %d symbols', k), 'Location', 'eastoutside');
    end
    xlabel('Symbol index n');
    save_fig(f1, fullfile(resultsDir, 'BPSK_Input.png'));

    %% Figure 2 - Walsh spreading codes
    f2 = figure('Name', 'Walsh Codes', 'Color', 'w', 'Position', [100 100 900 600]);
    for k = 1:K
        subplot(K, 1, k);
        stem(1:SF, C(k, :), 'filled', 'Color', colors(k, :), 'MarkerFaceColor', colors(k, :), 'MarkerEdgeColor', colors(k, :), ...
             'LineWidth', 1.5, 'MarkerSize', 6);
        hold on; plot([0.5 SF+0.5], [0 0], 'k-', 'LineWidth', 0.5); hold off;
        style_axes([0.5 SF+0.5], 1:SF);
        ylabel(sprintf('C_%d[i]', k));
        title(sprintf('User %d - Walsh code (row %d of H_{%d}):  [%s]', ...
              k, k, SF, strjoin(arrayfun(@(x) sprintf('%+d', x), C(k, :), ...
              'UniformOutput', false), ' ')));
        legend(sprintf('User %d code', k), 'Location', 'eastoutside');
    end
    xlabel('Chip index i');
    save_fig(f2, fullfile(resultsDir, 'Walsh_Codes.png'));

    %% Figure 3 - Spread signal (first nSpread symbols -> nSpread*SF chips)
    nChips = nSpread * SF;
    f3 = figure('Name', 'Spread Signals', 'Color', 'w', 'Position', [100 100 1000 700]);
    for k = 1:K
        subplot(K, 1, k);
        % chips of symbols 1..nSpread in transmission order
        chips = reshape(permute(spreadSignals(k, 1:nSpread, :), [3 2 1]), 1, nChips);
        hChips = stem(1:nChips, chips, 'filled', 'Color', colors(k, :), 'MarkerFaceColor', colors(k, :), 'MarkerEdgeColor', colors(k, :), ...
                      'LineWidth', 1.5, 'MarkerSize', 5);
        hold on;
        plot([0.5 nChips+0.5], [0 0], 'k-', 'LineWidth', 0.5);
        for n = 1:nSpread
            x0 = (n - 1) * SF + 0.5;
            x1 = n * SF + 0.5;
            % dashed line = value of the BPSK symbol held over its 8 chips
            hSym = plot([x0 x1], bpskSymbols(k, n) * [1 1], '--', ...
                 'Color', [0.4 0.4 0.4], 'LineWidth', 1.2);
            if n > 1
                plot([x0 x0], [-1.6 1.6], ':', 'Color', [0.3 0.3 0.3], 'LineWidth', 1);
            end
            text((x0 + x1) / 2, 1.42, sprintf('b_%d[%d] = %+d', k, n, ...
                 bpskSymbols(k, n)), 'HorizontalAlignment', 'center', 'FontSize', 9);
        end
        hold off;
        style_axes([0.5 nChips+0.5], 1:nChips);
        ylim([-1.7 1.7]);
        ylabel(sprintf('s_%d', k));
        title(sprintf('User %d - spread chips: symbol %s', k, ...
              'x Walsh code (8 chips per symbol)'));
        legend([hChips hSym], {'Spread chips', 'BPSK symbol level'}, ...
               'Location', 'eastoutside');
    end
    xlabel(sprintf('Chip index (symbol n occupies chips (n-1)*%d+1 ... n*%d)', SF, SF));
    save_fig(f3, fullfile(resultsDir, 'Spread_Signals.png'));

    fprintf('Figures saved to %s\n', resultsDir);
end

%% ---------------- local helpers ----------------
function style_axes(xl, xt)
    xlim(xl); ylim([-1.5 1.5]);
    set(gca, 'XTick', xt, 'YTick', [-1 0 1], 'FontSize', 9);
    grid on; box on;
end

function save_fig(fig, fileName)
    set(fig, 'PaperPositionMode', 'auto');
    print(fig, fileName, '-dpng', '-r150');
end
