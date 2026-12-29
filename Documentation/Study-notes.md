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
