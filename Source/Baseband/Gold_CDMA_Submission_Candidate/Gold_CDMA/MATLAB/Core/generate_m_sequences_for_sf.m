function [mSeq1,mSeq2,info] = generate_m_sequences_for_sf(m)
% GENERATE_M_SEQUENCES_FOR_SF
% Parameterized m-sequence generator for the SF comparison experiment.
% The team's original generate_m_sequences.m remains unchanged.
%
% Configurations:
% m=3: x^3+x+1, recurrence a(k+3)=a(k+1) XOR a(k), q=3
% m=4: x^4+x+1, recurrence a(k+4)=a(k+1) XOR a(k), q=7
% m=5: x^5+x^2+1, recurrence a(k+5)=a(k+2) XOR a(k), q=3
%
% q must be coprime to N=2^m-1 so decimation preserves m-sequence period.
% For m=4, q=7 gives an m-sequence but NOT a conventional preferred pair.
% That case remains exploratory; actual correlation values are measured.

if nargin ~= 1 || ~isnumeric(m) || ~isscalar(m) || ...
        ~isfinite(m) || m ~= fix(m) || ~ismember(m,[3 4 5])
    error('m must be one of the integer values 3, 4, or 5.');
end

switch m
    case 3
        taps = [1 0];
        poly = 'x^3 + x + 1';
        q = 3;
    case 4
        taps = [1 0];
        poly = 'x^4 + x + 1';
        q = 7;
    case 5
        taps = [2 0];
        poly = 'x^5 + x^2 + 1';
        q = 3;
end

N = 2^m-1;
if gcd(q,N) ~= 1
    error('Decimation factor q=%d must be coprime to N=%d.',q,N);
end

initialState = ones(1,m);
mSeq1 = zeros(1,N);
mSeq1(1:m) = initialState;

for k = 1:(N-m)
    feedback = 0;
    for t = taps
        feedback = xor(logical(feedback),logical(mSeq1(k+t)));
    end
    mSeq1(k+m) = double(feedback);
end

indices = mod(q*(0:N-1),N)+1;
mSeq2 = mSeq1(indices);

% Validate maximal-length periodic autocorrelation for both sequences.
b1 = 1-2*mSeq1;
b2 = 1-2*mSeq2;
auto1 = zeros(1,N);
auto2 = zeros(1,N);
for tau = 0:N-1
    auto1(tau+1) = sum(b1.*circshift(b1,[0 tau]));
    auto2(tau+1) = sum(b2.*circshift(b2,[0 tau]));
end

if auto1(1) ~= N || any(auto1(2:end) ~= -1) || ...
        auto2(1) ~= N || any(auto2(2:end) ~= -1)
    error('Configured sequence or decimation did not produce an m-sequence.');
end

info.degree = m;
info.period = N;
info.spreadingFactor = N;
info.primitivePolynomial = poly;
info.recurrenceTaps = taps;
info.initialState = initialState;
info.decimationFactor = q;
info.decimationCoprimeToPeriod = true;
info.autocorrelationValidated = true;
end
