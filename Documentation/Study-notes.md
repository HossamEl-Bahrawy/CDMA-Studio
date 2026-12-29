# Reading the CDMA experiments

## Follow a frame

The [transmitter](../Source/Cellular/cdma_transmit.m) maps 0 to −1 and 1 to +1. For each user it multiplies every symbol by the user’s chip sequence. The [channel](../Source/Cellular/cdma_channel.m) delays the three streams by 0, 7 and 15 chips and adds them. The receiver gets the composite samples and the frame format.

| Segment | 128-symbol pilot | 256-symbol pilot |
| --- | ---: | ---: |
| Training sequence | 15,872 chips | 31,744 chips |
| Silent guard | 24 chips | 24 chips |
| 1,000 payload bits | 124,000 chips | 124,000 chips |
| Total per user | 139,896 chips | 155,768 chips |

The guard is as long as the largest delay in the search. That keeps the last pilot window clear of the first payload symbol. Doubling the pilot adds 15,872 chips per user while leaving the payload unchanged.

## Find the code

The [cellular study](../Source/Cellular/run_cdma_bands.m) combines a four-element Walsh row with a 31-chip Gold sequence using a Kronecker product. The three resulting rows have zero pairwise inner products at zero lag. Shifting a row changes the overlap, which is why the receiver has to find the start of each signal before it can separate the users.

A pilot is a known sequence. For each user the receiver searches 25 candidate delays, then chooses the largest absolute correlation. The [replay function](../+studio/replay.m) reconstructs a trial from the saved seed and checks the estimated delays and error counts against the stored records.

## Reproduce frame 14

From the repository root in MATLAB, run the following.

```matlab
load('Reference/Cellular/Full_Frames.mat','F')
e = studio.replay(F,128,14,-10);
disp(e.rows(:,{'User','TrueLag','EstimatedLag','KnownErrors','EstimatedErrors'}))
```

| User | True delay | Estimated delay | Errors with true delay | Errors with estimated delay |
| --- | ---: | ---: | ---: | ---: |
| 1 | 0 | 0 | 320 | 320 |
| 2 | 7 | 12 | 336 | 446 |
| 3 | 15 | 15 | 320 | 320 |

Across all 100 frames at this setting, the receiver missed user 2 in frame 14, user 1 in frame 18 and user 3 in frame 78. Those three decisions added 110, 119 and 175 errors respectively. The total of 404 matches the difference between 98,861 and 98,457 errors in [ber.csv](../Reference/Cellular/ber.csv).

## Compare experiments on the same basis

- **Chip SNR** compares the measured composite chip power with the noise power. **Eb/N0** uses the energy per information bit. Check the horizontal axis before comparing curves across modules.
- **Known timing** and **estimated timing** use the same received samples within a trial. Different pilot lengths can use different noise samples.
- **Frame acquisition** requires correct timing for all three users. **BER** counts individual bit decisions. At 0 dB the 128-symbol receiver acquired all 100 frames and still had a BER of 0.07975.
- **Carrier selection** fixes a carrier for each link-budget calculation. Frequency hopping changes carrier according to a schedule within a transmission. FHSS was part of the course background and is outside the implemented chain.

## Files worth opening

[Frame layout](../Source/Cellular/cdma_format.m) · [Receiver](../Source/Cellular/cdma_receive.m) · [Frame-user trials](../Reference/Cellular/trials.csv) · [RF numerical reproduction](RF_REPRODUCTION.md)
