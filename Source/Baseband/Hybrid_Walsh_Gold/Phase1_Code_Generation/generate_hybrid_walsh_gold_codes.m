function [hybridCodes, info] = generate_hybrid_walsh_gold_codes(walshSF, goldLength)
% GENERATE_HYBRID_WALSH_GOLD_CODES
% Build user-specific Hybrid Walsh-Gold spreading codes.
%
% Hybrid code definition:
%       C_k = kron(W_k, G_k)
%
% Inputs:
%   walshSF   : 4 or 8
%   goldLength: 7, 15, or 31
%
% Outputs:
%   hybridCodes : K-by-(walshSF*goldLength) bipolar code matrix
%   info        : structure containing source codes and validation data
%
% Uses the existing project functions:
%   generate_walsh_codes
%   generate_m_sequences_for_sf
%   generate_gold_code
%
% No original team function is modified.

    narginchk(2, 2);

    if ~isnumeric(walshSF) || ~isscalar(walshSF) || ...
            ~ismember(walshSF, [4 8])
        error('walshSF must be either 4 or 8.');
    end

    if ~isnumeric(goldLength) || ~isscalar(goldLength) || ...
            ~ismember(goldLength, [7 15 31])
        error('goldLength must be 7, 15, or 31.');
    end

    K = 3;

    % Select fixed shifts already used in the Gold project comparisons.
    switch goldLength
        case 7
            shifts = [0 1 3];
        case 15
            shifts = [0 2 6]; % Exploratory pair; not a preferred-pair claim.
        case 31
            shifts = [0 5 12];
    end

    % Generate the first K rows of the Sylvester Walsh matrix.
    [H, walshCodes, walshOrthogonality] = ...
        generate_walsh_codes(walshSF, K); %#ok<ASGLU>

    % Generate the parameterized m-sequence pair for the requested length.
    m = round(log2(goldLength + 1));
    [mSeq1, mSeq2, goldSequenceInfo] = ...
        generate_m_sequences_for_sf(m);

    if numel(mSeq1) ~= goldLength || numel(mSeq2) ~= goldLength
        error('Generated m-sequence length does not match goldLength.');
    end

    % Generate one Gold sequence for each user.
    goldCodes = zeros(K, goldLength);
    goldBits = zeros(K, goldLength);

    for user = 1:K
        [goldBits(user,:), goldCodes(user,:)] = ...
            generate_gold_code(mSeq1, mSeq2, shifts(user));
    end

    % Form the serial/composite spreading code using Kronecker product.
    hybridSF = walshSF * goldLength;
    hybridCodes = zeros(K, hybridSF);

    for user = 1:K
        hybridCodes(user,:) = kron( ...
            walshCodes(user,:), goldCodes(user,:));
    end

    % Zero-lag normalized Gram/correlation matrix.
    correlationMatrix = ...
        (hybridCodes * hybridCodes.') / hybridSF;

    offDiagonal = correlationMatrix - eye(K);
    maxAbsZeroLagCrossCorrelation = max(abs(offDiagonal(:)));

    % Structural validations.
    if any(~ismember(hybridCodes(:), [-1 1]))
        error('Hybrid codes must contain bipolar chips {-1,+1} only.');
    end

    if size(unique(hybridCodes, 'rows'), 1) ~= K
        error('Duplicate Hybrid codes were generated.');
    end

    if any(abs(diag(correlationMatrix) - 1) > 1e-12)
        error('Hybrid code energy normalization check failed.');
    end

    % Orthogonality follows from distinct orthogonal Walsh rows at zero lag.
    if maxAbsZeroLagCrossCorrelation > 1e-12
        error('Zero-lag orthogonality validation failed.');
    end

    % Return reproducibility metadata.
    info.numberOfUsers = K;
    info.walshSF = walshSF;
    info.goldLength = goldLength;
    info.hybridSF = hybridSF;
    info.goldShifts = shifts;
    info.walshCodes = walshCodes;
    info.goldBits = goldBits;
    info.goldCodes = goldCodes;
    info.hybridCodes = hybridCodes;
    info.walshOrthogonalityMatrix = walshOrthogonality;
    info.correlationMatrix = correlationMatrix;
    info.maxAbsZeroLagCrossCorrelation = ...
        maxAbsZeroLagCrossCorrelation;
    info.goldSequenceInfo = goldSequenceInfo;
    info.goldLength15IsExploratory = (goldLength == 15);
end
