# Deployment checklist

- Compile with `solc` 0.8.20 or newer and confirm `PiecewiseRewardCurve.bin` and `.abi` are present.
- Deploy the contract and record the owner address.
- Confirm the origin point is `(0, 0)` by reading `pointAt(0)`.
- Append curve points in strictly increasing timestamp order.
- Confirm each cumulative amount is greater than or equal to the previous amount.
- Spot-check `emissionAt` at the first point, a midpoint, and a time after the last point.
- Verify `rewardBetween` reverts when the start time is greater than the end time.
- Transfer ownership only after the point set is reviewed.
- Publish the ABI and the deployment block number with the release notes.
