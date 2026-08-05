# piecewise-reward-curve

PiecewiseRewardCurve stores an append-only table of cumulative reward points and returns linearly interpolated emissions through emissionAt(time). The contract is a single self-contained Solidity file with no imports.

## Quick start

Install solc 0.8.20 or newer, then compile the contract:

```bash
bash scripts/compile.sh ./build
```

The helper writes PiecewiseRewardCurve.bin and PiecewiseRewardCurve.abi under ./build.

## Script flags

| Flag or variable | Default | Meaning |
| --- | --- | --- |
| first argument | build/ (repo root) | Output directory for compiler artifacts |
| SOLC_BIN | solc | Solidity compiler executable |
| --help | not set | Print the compile helper usage text |

The helper scans src/ for .sol files and invokes solc --bin --abi --overwrite for each file.

## Exit codes

| Code | Meaning |
| --- | --- |
| 0 | All contracts compiled |
| 1 | Missing source or compiler failure |
| 2 | Invalid output directory argument |

## Sample input and output

```bash
$ bash scripts/compile.sh ./build
compiling src/PiecewiseRewardCurve.sol
artifacts written to /path/to/repo/build
```

```text
$ ls build
PiecewiseRewardCurve.abi  PiecewiseRewardCurve.bin
```

## Curve API

emissionAt(uint64 time) returns the cumulative reward at time. Points must use strictly increasing timestamps and non-decreasing cumulative amounts. Times after the last point return the last amount; times before the first point return zero.

```solidity
curve.addPoint(1_700_000_000, 25_000 ether);
uint128 reward = curve.emissionAt(1_700_000_500);
```

The helper functions emissionAtMany, rewardBetween, and pointPage keep multi-point reads in one call.

## Tests and checks

```bash
bash scripts/compile.sh /tmp/curve-build
solc --version
```

A clean compile is the test gate for this snapshot. Deployment notes live in docs/deployment-checklist.md; storage and gas observations live in docs/gas-notes.md.
