function BER_theory = calculate_theoretical_ber(EbN0_dB)
%CALCULATE_THEORETICAL_BER Coherent uncoded BPSK BER in real AWGN.
% BER = Q(sqrt(2*Eb/N0)) = 0.5*erfc(sqrt(Eb/N0)).

validateattributes(EbN0_dB, {'numeric'}, {'real','finite'});

EbN0_linear = 10.^(EbN0_dB ./ 10);
BER_theory = 0.5 .* erfc(sqrt(EbN0_linear));
end
