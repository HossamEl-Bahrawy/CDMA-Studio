function [receivedSignal, noise, noisePower, measuredSNR] = ...
    apply_awgn_channel(compositeSignal, SNR_dB)
% APPLY_AWGN_CHANNEL
% Adds real-valued AWGN to a composite multi-user CDMA signal.
%
% Inputs:
%   compositeSignal : Nbits x SF matrix
%   SNR_dB          : Target SNR in dB
%
% Outputs:
%   receivedSignal  : Noisy received signal
%   noise           : Generated Gaussian noise
%   noisePower      : Theoretical noise power
%   measuredSNR     : Actual measured SNR in dB

    %% 1. Validate Composite Signal

    if ~isnumeric(compositeSignal) || ...
            ~isreal(compositeSignal) || ...
            isempty(compositeSignal) || ...
            ~ismatrix(compositeSignal)

        error('compositeSignal must be a non-empty real numeric matrix.');

    end

    if any(~isfinite(compositeSignal(:)))

        error('compositeSignal must contain finite values.');

    end

    %% 2. Validate SNR

    if ~isnumeric(SNR_dB) || ...
            ~isscalar(SNR_dB) || ...
            ~isreal(SNR_dB) || ...
            ~isfinite(SNR_dB)

        error('SNR_dB must be a finite real numeric scalar.');

    end

    %% 3. Calculate Signal Power

    signalPower = mean(compositeSignal(:).^2);

    if signalPower <= 0

        error('Composite signal power must be greater than zero.');

    end

    %% 4. Calculate Theoretical Noise Power

    noisePower = signalPower / (10^(SNR_dB/10));

    %% 5. Generate Gaussian Noise

    noise = sqrt(noisePower) .* randn(size(compositeSignal));

    %% 6. Add Noise to Composite Signal

    receivedSignal = compositeSignal + noise;

    %% 7. Calculate Actual Measured SNR

    measuredNoisePower = mean(noise(:).^2);

    measuredSNR = 10*log10(signalPower / measuredNoisePower);

end