# Reproducing the archived RF calculation

The supplied code projects one RF chip onto the sampled local oscillator. The mathematical estimate is the dot product of the received samples and oscillator divided by the oscillator energy. In floating-point arithmetic, grouping products differently changes low bits of both sums. MATLAB dot on this machine produced different chip values when its thread count changed. No single tested thread setting reproduced all archived chips.

## Correction

The private run uses the original time grid, phase, oscillator, spreading codes and passband samples. Both dot products use the same deterministic kernel. For sample i starting at zero, accumulator i modulo 32 receives a fused multiply-add. A binary reduction combines lanes at strides 8, 16, 4, 2 and 1, in that order. The final division is unchanged. The kernel has no access to the reference or expected errors. This arithmetic order reproduced the stored results. The exact hardware used to create the archive is unknown.

The C source and Windows x64 binary are in +studio. The binary requires an FMA-capable processor. Tests/GUI/build_rf.ps1 builds a separate binary in a temporary folder using the clang and lld tools bundled with this MATLAB R2024a installation. No compiler is needed to run the included binary. The release MEX SHA-256 is 914A2E6CA4E983EC6884D8656E7E3D34D06BC7A6AC781410DDC61E156034B0EB. A rebuild can differ in the linker timestamp.

## Verification

Run from the extracted project directory in MATLAB.

    addpath('Tests/GUI')
    check_order
    out = studio.runStrict('cellular',100)
    disp(readtable(fullfile(out,'Cellular','Continuous_Results','regression.csv')))

Studio also uses this path for the cellular part of all. The original files in Source are only read. The only scientific edit occurs in the newly created private run directory before simulation. The standalone cdma_run still uses MATLAB dot and remains a baseline for comparison.

[The thread check](../Tests/Evidence/order.log) records 264 recovered chips per thread setting, with no differences.

The full suite requires the saved status, all nine exact CSV flags, the original comparator on regenerated MAT output and independent equality in studio.auditRF. A negative control changes one hybrid chip by one representable step in memory and redirects comparator output to a disposable directory. In the log, rf = 0 immediately before NEGATIVE_CONTROL_PASS is this intentional rejection. The archived inputs and genuine runs are never changed.
