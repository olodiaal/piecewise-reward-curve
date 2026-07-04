// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title PiecewiseRewardCurve
/// @notice Append-only cumulative reward curve with linear interpolation between points.
/// @dev Times are Unix seconds. Amounts are cumulative reward units, not per-second rates.
interface IEmissionCurve {
    function emissionAt(uint64 time) external view returns (uint128);
}

/// @notice Math helpers for linear interpolation on unsigned integer coordinates.
library CurveMath {
    /// @notice Interpolate between two cumulative amounts at a given time.
    /// @dev Caller must guarantee toTime > fromTime and atTime within range.
    function interpolate(
        uint64 fromTime,
        uint64 toTime,
        uint128 fromAmount,
        uint128 toAmount,
        uint64 atTime
    ) internal pure returns (uint128) {
        if (atTime <= fromTime) return fromAmount;
        if (atTime >= toTime) return toAmount;
        uint256 elapsed = uint256(atTime - fromTime);
        uint256 span = uint256(toTime - fromTime);
        uint256 delta = uint256(toAmount - fromAmount);
        return fromAmount + uint128((delta * elapsed) / span);
    }
}

/// @notice Stores an append-only reward curve and answers emission queries.
contract PiecewiseRewardCurve is IEmissionCurve {
    struct Point {
        uint64 timestamp;
        uint128 cumulativeAmount;
    }

    address public owner;
    Point[] private _points;

    event PointAdded(uint256 indexed index, uint64 timestamp, uint128 cumulativeAmount);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    error NotOwner(address caller);
    error EmptyCurve();
    error TimeNotIncreasing(uint64 previousTime, uint64 newTime);
    error AmountDecreasing(uint128 previousAmount, uint128 newAmount);
    error TimeRangeReversed(uint64 fromTime, uint64 toTime);
    error IndexOutOfBounds(uint256 index, uint256 length);
    error LengthMismatch(uint256 timestampsLength, uint256 amountsLength);
    error ZeroAddress();

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner(msg.sender);
        _;
    }

    constructor() {
        owner = msg.sender;
        _points.push(Point({timestamp: 0, cumulativeAmount: 0}));
        emit PointAdded(0, 0, 0);
    }

    /// @notice Return the cumulative emission at a timestamp.
    /// @dev Uses binary search over stored points and clamps outside the curve.
    function emissionAt(uint64 time) public view override returns (uint128) {
        uint256 length = _points.length;
        if (length == 0) return 0;
        if (time <= _points[0].timestamp) return _points[0].cumulativeAmount;

        Point memory last = _points[length - 1];
        if (time >= last.timestamp) return last.cumulativeAmount;

        uint256 low = 0;
        uint256 high = length - 1;
        while (low + 1 < high) {
            uint256 mid = (low + high) / 2;
            if (_points[mid].timestamp <= time) {
                low = mid;
            } else {
                high = mid;
            }
        }

        Point memory left = _points[low];
        Point memory right = _points[low + 1];
        return CurveMath.interpolate(
            left.timestamp,
            right.timestamp,
            left.cumulativeAmount,
            right.cumulativeAmount,
            time
        );
    }

    /// @notice Batch view for many timestamps.
    function emissionAtMany(uint64[] calldata times) external view returns (uint128[] memory amounts) {
        amounts = new uint128[](times.length);
        for (uint256 i = 0; i < times.length; i++) {
            amounts[i] = emissionAt(times[i]);
        }
    }

    /// @notice Return the rewards accrued between two timestamps.
    /// @dev Reverts when fromTime is greater than toTime.
    function rewardBetween(uint64 fromTime, uint64 toTime) external view returns (uint128) {
        if (fromTime > toTime) revert TimeRangeReversed(fromTime, toTime);
        return emissionAt(toTime) - emissionAt(fromTime);
    }

    /// @notice Append one curve point. Only the owner may append.
    function addPoint(uint64 timestamp, uint128 cumulativeAmount) external onlyOwner returns (uint256 index) {
        index = _appendPoint(timestamp, cumulativeAmount);
    }

    /// @notice Append several points in one transaction.
    function addPoints(uint64[] calldata timestamps, uint128[] calldata amounts) external onlyOwner returns (uint256 added) {
        if (timestamps.length != amounts.length) {
            revert LengthMismatch(timestamps.length, amounts.length);
        }
        for (uint256 i = 0; i < timestamps.length; i++) {
            _appendPoint(timestamps[i], amounts[i]);
        }
        added = timestamps.length;
    }

    /// @notice Number of stored points, including the origin point.
    function pointCount() external view returns (uint256) {
        return _points.length;
    }

    /// @notice Read a stored point by index.
    function pointAt(uint256 index) external view returns (Point memory) {
        if (index >= _points.length) revert IndexOutOfBounds(index, _points.length);
        return _points[index];
    }

    /// @notice Read a page of stored points.
    function pointPage(uint256 offset, uint256 limit) external view returns (Point[] memory page) {
        uint256 length = _points.length;
        if (offset >= length) revert IndexOutOfBounds(offset, length);
        uint256 end = offset + limit;
        if (end > length) end = length;
        page = new Point[](end - offset);
        for (uint256 i = 0; i < page.length; i++) {
            page[i] = _points[offset + i];
        }
    }

    /// @notice Read the latest stored point.
    function latestPoint() external view returns (Point memory) {
        uint256 length = _points.length;
        if (length == 0) revert EmptyCurve();
        return _points[length - 1];
    }

    /// @notice Transfer ownership of the append-only curve.
    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert ZeroAddress();
        address previous = owner;
        owner = newOwner;
        emit OwnershipTransferred(previous, newOwner);
    }

    function _appendPoint(uint64 timestamp, uint128 cumulativeAmount) private returns (uint256 index) {
        uint256 length = _points.length;
        Point memory last = _points[length - 1];
        if (timestamp <= last.timestamp) revert TimeNotIncreasing(last.timestamp, timestamp);
        if (cumulativeAmount < last.cumulativeAmount) {
            revert AmountDecreasing(last.cumulativeAmount, cumulativeAmount);
        }
        _points.push(Point({timestamp: timestamp, cumulativeAmount: cumulativeAmount}));
        index = length;
        emit PointAdded(index, timestamp, cumulativeAmount);
    }
}
