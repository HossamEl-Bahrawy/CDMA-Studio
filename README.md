# CDMA Studio

**Three users share one channel. How does the receiver know where each signal starts?**

We built a MATLAB simulator to follow three independent bit streams from the transmitter to the receiver. Each user has a different spreading code. By the time the signals reach the receiver, they overlap, arrive at different times and pick up noise.

[Run in MATLAB](#run-in-matlab) · [Project report](Reports/CDMA_Report.pdf) · [Presentation](Documentation/CDMA_presentation.html) · [Browse 27 plots](Project%20guide.html) · [Explore the trials](Study.html)

![CDMA Studio comparing Walsh, Gold and hybrid spreading in the Results Explorer](Documentation/performance.png)

## Five chips late

In frame 14, user 2 arrived **7 chips** after the frame boundary. With a 128-symbol pilot at −10 dB, the strongest correlation peak appeared at **12 chips**. The receiver started five chips late and made 446 errors in 1,000 payload bits. Giving the detector the true delay reduced that count to 336 on the same received signal.

![MATLAB replay of frame 14 for user 2. The dashed line marks the true delay of seven chips.](Documentation/pilot-search.png)

The right-hand plot shows the corresponding 256-symbol trial. Its peak landed on the correct chip. The two pilot lengths use separate noise draws, so we also compared them over 100 frames each.

| Pilot length | Frames with all three delays correct at −10 dB | Bit error rate |
| --- | ---: | ---: |
| 128 symbols | 97 / 100 | 0.32954 |
| 256 symbols | 100 / 100 | 0.32609 |

The longer pilot took twice as many training symbols. It recovered all three delays in every frame of this run, but noise still corrupted roughly one in three payload bits. Getting the timing right only solves part of the problem.

[Frame records](Reference/Cellular/trials.csv) · [Acquisition results](Reference/Cellular/acquisition.csv) · [Receiver code](Source/Cellular/cdma_receive.m)

## Inside the simulator

| Stage | What you can inspect |
| --- | --- |
| Baseband | Walsh, m-sequence, Gold and hybrid Walsh–Gold codes, chip streams and cross-correlation |
| Transmitter | BPSK mapping, spreading, pilot insertion and the silent guard interval |
| Channel | The sum of three delayed signals with additive white Gaussian noise |
| Receiver | Pilot search, delay estimates, despreading and bit decisions |
| Passband | Walsh at 16 kHz and hybrid Walsh–Gold at 248 kHz |
| Cellular frequencies | The same CDMA link model at 1842.50 MHz and 3500.01 MHz |

The hybrid sequence combines a length-4 Walsh code with a length-31 Gold sequence, giving 124 chips per symbol. In the [receiver](Source/Cellular/cdma_receive.m), the search covers delays from 0 to 24 chips. The true channel delays stay outside that search and serve as a reference when we score the decisions.

## Bit error rate

We kept the pilot at 128 symbols and swept the energy per bit relative to noise density. Each point covers 100 frames, three users and 1,000 payload bits per user per frame.

![MATLAB bit error rate curve for the hybrid link with a 128-symbol pilot](Documentation/ber.png)

At 0 dB, all three delays were correct in every frame, yet the receiver still made **23,925 bit errors**. At 5 dB that fell to **1,893** over the same number of bits.

[Error counts and BER](Reference/Cellular/ber.csv) · [Theoretical comparison](Reference/Cellular/theory.csv)

## Two carrier frequencies

![MATLAB link budget versus distance for 1842.50 MHz and 3500.01 MHz](Documentation/carriers.png)

At 1 km the model gave 2.88 dB at 1842.50 MHz and −2.69 dB at 3500.01 MHz. The 5.57 dB gap comes from the frequency term in the path-loss model. We used carrier frequencies from LTE Band 3 and NR n78 for these calculations. The simulator does not implement either cellular protocol or a frequency-hopping radio.

[Link budget](Reference/Cellular/linkBudget.csv) · [RF projection checks](Reference/Cellular/rfCheck.csv)

## Run in MATLAB

We tested the desktop app on Windows x64 with MATLAB R2024a. Extract the project to a short, writable folder such as `C:\CDMA`. Set that folder as MATLAB’s Current Folder. Add only the root to the path because several modules use the same function names.

```matlab
START_GUI
```

Choose **Reference → Cellular Bands → Synchronization**. Select 128 pilot symbols, −10 dB, frame 14 and user 2. Switch to 256 symbols to compare the peaks. The screenshot below shows user 1 in that same frame.

![Pilot search for the first user in frame 14](Documentation/sync.png)

### Run from the Command Window

```matlab
out = cdma_run('quick');             % Six clean-link checks
web(fullfile(out,'Results.html'))    % Browse the new run
plot_study                            % Rebuild the three plots above
```

Each run writes to a separate folder under `Runs/`. The desktop app starts a second MATLAB process for simulations. Keep at least 1 GB free for new runs.

For the full cellular comparison, use `studio.runStrict('cellular',100)`. The supplied Windows x64 MEX requires an FMA-capable processor. Its [C source](+studio/rfDot.c) and [reproduction notes](Documentation/RF_REPRODUCTION.md) explain why the order of floating-point operations matters here.

### Verification

| Clean receiver | Bits checked | Errors |
| --- | ---: | ---: |
| Walsh | 300,000 | 0 |
| M-sequence | 300,000 | 0 |
| Gold | 300,000 | 0 |
| Hybrid H3 | 3,000 | 0 |

These are noiseless checks. The [original test log](Tests/Evidence/suite/results.md) records 26 passes for the development build. For the packaged version we repeated the six quick workflows, checked the archived signal and RF values, and opened the desktop views. The RF projections matched the saved chips with one, two and six threads.

[User guide](GUI_README.md) · [Architecture](ARCHITECTURE.md) · [Limitations](KNOWN_LIMITATIONS.md) · [Technical notes](Documentation/Study-notes.md)

## Project team

[Jihad Yasser](https://github.com/JihadYasserr), [Shahd Khaled](https://github.com/Shahd-Khaled281), [Mahmoud Mohamed](https://github.com/mahmoudmohamedd1), [Hossam Ahmed](https://github.com/HossamEl-Bahrawy) and [Mohamed Hisham](https://github.com/MohamedElsadek3)

Mobile Communication · Benha National University · Faculty of Engineering

Course professor · Dr. Rokaya Mounir
