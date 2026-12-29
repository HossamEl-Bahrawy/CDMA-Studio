function result = analyze_awgn_variance(noise, theoreticalNoiseVariance, targetSNR_dB)
%ANALYZE_AWGN_VARIANCE Analyze real AWGN before despreading.
% noise: Nbits x SF real noise matrix returned by apply_awgn_channel.
% theoreticalNoiseVariance: scalar noisePower returned by that function.

validateattributes(noise, {'numeric'}, {'2d','nonempty','real','finite'});
validateattributes(theoreticalNoiseVariance, {'numeric'}, ...
    {'scalar','real','finite','positive'});
validateattributes(targetSNR_dB, {'numeric'}, {'scalar','real','finite'});

result.targetSNR_dB = targetSNR_dB;
result.theoreticalVariance = theoreticalNoiseVariance;
result.measuredMean = mean(noise(:));
result.measuredVariance = var(noise(:), 1); % population variance, consistent with generated variance
result.varianceError = result.measuredVariance - result.theoreticalVariance;
result.relativeVarianceError = result.varianceError / result.theoreticalVariance;
result.measuredNoisePower = mean(noise(:).^2);
end
