# Gas and storage notes

## Storage layout

- `owner` occupies one slot.
- `_points` is a dynamic array. Each `Point` packs `uint64 timestamp` and `uint128 cumulativeAmount` into a single 32-byte slot.
- The array length occupies its own slot; point data starts at `keccak256(slot)`.

## Read costs

- `emissionAt` performs a binary search over stored points, so cost grows with `log2(pointCount)`.
- `emissionAtMany` amortizes calldata and external call overhead across many timestamps.
- `pointPage` caps the returned page at the remaining length, so callers should request bounded pages.

## Write costs

- `addPoint` writes one packed point and emits one event.
- `addPoints` writes each point and emits one event per point; the shared transaction base cost is paid once.
- Monotonic checks are constant time and do not scan history.

## Interpolation notes

- Interpolation uses integer division, so values round down to the nearest reward unit.
- The final point acts as a plateau: later timestamps return the latest cumulative amount.
