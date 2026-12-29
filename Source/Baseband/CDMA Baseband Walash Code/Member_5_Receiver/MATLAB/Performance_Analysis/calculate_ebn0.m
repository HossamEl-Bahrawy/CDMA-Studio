function [EbN0_dB, EbN0_linear] = calculate_ebn0(SNR_dB, K, SF)
%CALCULATE_EBN0 Convert composite chip-level SNR to per-user Eb/N0.
% Applies to this project's unnormalized BPSK/Walsh model with real AWGN
% and the convention sigma^2 = N0/2:
% Eb/N0 = SF * SNR_linear / (2*K).

validateattributes(SNR_dB, {'numeric'}, {'real','finite','vector'});
validateattributes(K, {'numeric'}, {'scalar','integer','positive'});
validateattributes(SF, {'numeric'}, {'scalar','integer','positive'});

SNR_linear = 10.^(SNR_dB ./ 10);
EbN0_linear = (SF .* SNR_linear) ./ (2 .* K);
EbN0_dB = 10 .* log10(EbN0_linear);
end
