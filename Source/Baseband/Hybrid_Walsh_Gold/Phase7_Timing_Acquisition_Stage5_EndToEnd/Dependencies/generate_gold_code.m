function [goldBits, goldBipolar] = generate_gold_code(mSeq1, mSeq2, shift)
% GENERATE_GOLD_CODE
% Generates one Gold sequence from a preferred pair of m-sequences.
%
% This is Jihad's task. The two m-sequences are supplied by Shahd's
% generate_m_sequences.m function; this function does NOT generate LFSRs.
%
% Inputs:
%   mSeq1, mSeq2 : equal-length binary m-sequences (0/1)
%   shift        : integer cyclic shift, from 0 to length(mSeq2)-1
%
% Outputs:
%   goldBits     : binary Gold sequence (0/1)
%   goldBipolar  : bipolar Gold sequence (+1/-1), where 0 -> +1 and 1 -> -1
%
% Definition:
%   goldBits = mSeq1 XOR circshift(mSeq2, shift)
%
% For this project's selected degree-5 pair, each sequence has length 31.

    narginchk(3, 3);

    if ~isnumeric(mSeq1) || ~isvector(mSeq1) || isempty(mSeq1) || ...
       ~isnumeric(mSeq2) || ~isvector(mSeq2) || isempty(mSeq2)
        error('mSeq1 and mSeq2 must be non-empty numeric vectors.');
    end

    if numel(mSeq1) ~= numel(mSeq2)
        error('mSeq1 and mSeq2 must have the same length.');
    end

    if ~all(ismember(mSeq1(:), [0 1])) || ...
       ~all(ismember(mSeq2(:), [0 1]))
        error('Both m-sequences must contain only binary values (0/1).');
    end

    L = numel(mSeq1);
    if ~isnumeric(shift) || ~isscalar(shift) || ~isreal(shift) || ...
       ~isfinite(shift) || shift ~= floor(shift) || shift < 0 || shift >= L
        error('shift must be an integer from 0 to L-1.');
    end

    % Normalize both inputs to row vectors.
    mSeq1 = double(mSeq1(:).');
    mSeq2 = double(mSeq2(:).');

    % Apply the requested relative cyclic shift to the second sequence.
    shiftedSeq2 = circshift(mSeq2, [0 shift]);

    % Gold-code construction in binary form.
    goldBits = xor(logical(mSeq1), logical(shiftedSeq2));
    goldBits = double(goldBits);

    % Bipolar mapping compatible with the project's Walsh chips (+1/-1).
    goldBipolar = 1 - 2*goldBits;
end
