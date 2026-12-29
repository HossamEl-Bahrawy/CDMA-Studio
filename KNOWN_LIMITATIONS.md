# Known limitations

- The unchanged standalone cdma_run uses the local numerical library and can still fail the archived RF comparison. Studio and studio.runStrict use an explicit reduction order. The included MEX requires Windows x64 with hardware FMA. Other systems and MATLAB versions are unverified. No tolerance fallback is used.
- Gold length 15 and hybrid H2/H5 are exploratory. The implementation does not claim preferred-pair validation for that construction. The phase assignments of a single M-sequence can coincide under delay.
- The report studies retain fixed seeds, payloads, noise definitions, validated rates, carriers and multiuser assumptions. Studio limits noisy sweeps to 1–100 frames per point. Live experiments use the same project primitives but have independent inputs and are not replacements for the report baselines. Carrier tracking, live RF, arbitrary RF sampling and radio standard protocol stacks are outside the supplied model.
- Waveform windows and MAT previews are bounded. Saved RF experiments retain noiseless traces and aggregate noisy results. Replayed payloads are supported where trial records and RNG settings exist. Screenshots of wide layouts are viewport captures on a smaller display.
- Windows MATLAB R2024a is the tested target. File pickers, alerts, table headers, scrollbars and inactive controls can use system colors. The PDF requires a local viewer. The HTML index and guide use the built-in Studio viewer. Large original scripts may take minutes. An interrupted private output may include partial files.


## Viewing and testing boundaries

The public copy includes the PDF and an offline HTML presentation. Open both from the extracted project.
