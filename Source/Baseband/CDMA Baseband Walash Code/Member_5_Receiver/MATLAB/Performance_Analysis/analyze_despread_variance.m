function result = analyze_despread_variance(noise, C, theoreticalNoiseVariance)
% ANALYZE_DESPREAD_VARIANCE
% Measure AWGN variance after Walsh despreading.
%
% noise: Nbits x SF noise matrix.
% C: K x SF Walsh-code matrix.
% The same despreader normalization (division by SF) is applied.

validateattributes(noise, {'numeric'}, ...
    {'2d', 'nonempty', 'real', 'finite'});

validateattributes(C, {'numeric'}, ...
    {'2d', 'nonempty', 'real', 'finite'});

validateattributes(theoreticalNoiseVariance, {'numeric'}, ...
    {'scalar', 'real', 'finite', 'positive'});

[Nbits, SF] = size(noise);
[K, codeSF] = size(C);

assert(codeSF == SF, ...
    'Noise chip dimension must match code length.');

assert(all(abs(C(:)) == 1), ...
    'Expected bipolar Walsh chips (+1/-1).');

% Despread the noise for all users.
% Result dimensions: Nbits x K
despreadNoise = (noise * C.') / SF;

% Calculate variance across all bits for each user.
% Dimension 1 = rows (bits).
% Result dimensions: 1 x K, then transpose to K x 1.
measuredVariancePerUser = var(despreadNoise, 1, 1).';

% Theoretical variance after despreading.
theoreticalVariance = theoreticalNoiseVariance / SF;

% Return results.
result.despreadNoise = despreadNoise;
result.measuredVariancePerUser = measuredVariancePerUser;
result.theoreticalVariance = theoreticalVariance;
result.Nbits = Nbits;
result.K = K;
result.SF = SF;

end
