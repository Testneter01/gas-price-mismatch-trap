// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ITrap} from "drosera-contracts/interfaces/ITrap.sol";

/// @title GasPriceMismatchTrap
/// @notice Simulates detection of high observed gas price relative to the block's base fee
/// @dev Uses the Calldata Tail pattern to accept observedGasPrice from the operator
contract GasPriceMismatchTrap is ITrap {
    // ========= CONFIGURATION =========
    // CRITICAL: Must be updated in GasPriceMismatchResponse too
    string constant DISCORD_NAME = "defiengr05";
    uint256 constant VERSION = 1;
    // Multiplier: A ratio > THRESHOLD * 1e18 will trigger a breach
    uint256 public constant THRESHOLD = 2;
    // Number of consecutive breaches required to trigger a response
    uint256 public constant MIN_BREACHES = 2;
    // Number of historical samples to check (must match block_sample_size in drosera.toml)
    uint256 public constant SAMPLE_SIZE = 3; 

    // ========= TRAP INTERFACE =========
    /**
     * @notice Collects current block data and an observed gas price passed in the calldata tail.
     * @dev Expected calldata tail after 4-byte selector: abi.encode(uint256 observedGasPrice)
     */
    function collect() external view override returns (bytes memory) {
        uint256 baseFee = block.basefee;
        uint256 observedGasPrice = 0;

        // Check for calldata tail after the 4-byte function selector (0x...)
        if (msg.data.length >= 4 + 32) {
            // Decode the uint256 observedGasPrice from the tail
            (observedGasPrice) = abi.decode(msg.data[4:], (uint256));
        }
        
        // Calculate ratio (scaled by 1e18)
        uint256 ratio = baseFee == 0 ? 0 : (observedGasPrice * 1e18) / baseFee;

        // Omit DISCORD_NAME to keep sample lean
        return abi.encode(VERSION, baseFee, observedGasPrice, ratio, block.number, block.timestamp);
    }

    function shouldRespond(bytes[] calldata data)
        external
        pure
        override
        returns (bool shouldTrigger, bytes memory responseData)
    {
        // Harden the planner-safety edge: check data length and first element's length
        if (data.length == 0 || data[0].length == 0) return (false, "");

        // Determine how many samples to check, up to the defined SAMPLE_SIZE
        uint256 toCheck = data.length < SAMPLE_SIZE ? data.length : SAMPLE_SIZE;
        uint256 breaches = 0;

        // Collect current data for the response payload if triggered
        (
            uint256 version,
            uint256 baseFee,
            uint256 gasPrice,
            uint256 ratio,
            uint256 blockNumber,
            uint256 timestamp
        ) = abi.decode(data[0], (uint256, uint256, uint256, uint256, uint256, uint256));

        if (version != VERSION) return (false, "");
        if (baseFee == 0 || gasPrice == 0) return (false, "");

        // Check historical samples for consecutive breaches
        for (uint256 i = 0; i < toCheck; i++) {
            if (data[i].length == 0) continue;
            
            // Only decode the fields needed for the check
            (, uint256 bf, uint256 gp, uint256 r,,) = abi.decode(data[i], (uint256, uint256, uint256, uint256, uint256, uint256));
            
            // Breach check: ratio > THRESHOLD * 1e18 (e.g., ratio > 2.0 * 10^18)
            if (bf > 0 && gp > 0 && r > (THRESHOLD * 1e18)) {
                breaches++;
            }
        }
        
        // Trigger if the required number of breaches occurred in the sample window
        shouldTrigger = (breaches >= MIN_BREACHES);

        if (shouldTrigger) {
            // Encode response payload, including DISCORD_NAME here (not in collect)
            responseData = abi.encode(DISCORD_NAME, baseFee, gasPrice, ratio, blockNumber, timestamp);
            return (true, responseData);
        }
        return (false, "");
    }

    // ========= HELPERS =========
    function getConfig() external pure returns (uint256 threshold, uint256 minBreaches, uint256 sampleSize) {
        return (THRESHOLD, MIN_BREACHES, SAMPLE_SIZE);
    }
}
