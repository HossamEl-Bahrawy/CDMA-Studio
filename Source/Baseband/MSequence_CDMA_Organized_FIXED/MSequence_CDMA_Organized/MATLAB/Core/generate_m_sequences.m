

function [mSeq1, mSeq2, info] = generate_m_sequences()
% GENERATE_M_SEQUENCES
% Generates a degree-5 preferred pair of binary m-sequences.
%
% This is Shahd's task: generate the two m-sequences required by the
% Gold-code generator. The selected construction is:
%   Primitive polynomial: x^5 + x^2 + 1
%   Recurrence: a(k+5) = a(k+2) XOR a(k)
%   Initial state: [1 0 0 0 0]
%   Period: 2^5 - 1 = 31
%   Preferred-pair decimation: q = 3
%
% Outputs:
%   mSeq1, mSeq2 : 1x31 binary row vectors (values 0/1)
%   info         : structure describing the construction
%
% IMPORTANT: This function deliberately fixes n=5 and q=3. Do not change
% the polynomial, initial state, or decimation independently without
% rechecking that the pair remains a valid preferred pair.

    n = 5;
    L = 2^n - 1;
    initialState = [1 0 0 0 0];
    q = 3;

    % Generate the first m-sequence from the recurrence.
    mSeq1 = zeros(1, L);
    mSeq1(1:n) = initialState;

    for k = 1:(L-n)
        mSeq1(k+n) = xor(mSeq1(k+2), mSeq1(k));
    end

    % Generate the second sequence by decimation modulo 31.
    % q=3 is selected for the degree-5 preferred-pair construction.
    indices = mod(q * (0:L-1), L) + 1;
    mSeq2 = mSeq1(indices);

    info.degree = n;
    info.period = L;
    info.primitivePolynomial = 'x^5 + x^2 + 1';
    info.recurrence = 'a(k+5) = a(k+2) XOR a(k)';
    info.initialState = initialState;
    info.decimationFactor = q;
    info.outputFormat = 'Binary (0/1)';
end