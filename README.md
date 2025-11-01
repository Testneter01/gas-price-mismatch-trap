# Drosera Gas Price Mismatch Monitor (Simulated Data Template)

This repository contains a Drosera Trap designed to monitor significant deviations between the observed gas price of a transaction and the block's `basefee`.

This trap is specifically configured as a **Simulated Data Template** using the Calldata Tail pattern to ensure reliable testing and deployment on testnets like Hoodi, which lack reliable external dApps for on-chain price data.

## 🛠️ Implementation Details

### 1. Trap Contract: `GasPriceMismatchTrap.sol`

The `collect()` function uses the **Calldata Tail** pattern to receive the critical gas price data from the off-chain operator:

* It reads the current `block.basefee` on-chain.
* It decodes an `observedGasPrice` from `msg.data` (the calldata tail). If no data is passed, it defaults to zero.
* It calculates the `ratio` (`observedGasPrice / baseFee`) and ABI-encodes all data for storage.

The `shouldRespond()` function then performs the core logic:

* It checks the last **3 historical samples** (`block_sample_size = 3`).
* It triggers a response only if **2 or more consecutive breaches** (ratio > 2x) are detected within that sample window. This provides necessary history-based filtering.

### 2. Response Contract: `GasPriceMismatchResponse.sol`

The response contract is structured with a key security fix based on reviewer feedback:

* It uses the `onlyOperator()` modifier, which requires the calling address (the Drosera Operator EOA) to be explicitly whitelisted via the `setOperator(address, bool)` function.
* It saves anomaly records to a state variable upon successful execution of `handleMismatch(bytes)`.

## 🧪 Testing and Usage

Since the trap is a Simulated Data Template, the `collect()` function requires a manually injected value in the calldata tail to trigger the logic.

To manually test the trap's logic and trigger a breach, the Drosera operator must call the `collect()` function with an `observedGasPrice` that is high enough to trip the threshold (e.g., $2 \times$ `basefee`).

**Example Triggering Call (Off-chain):**

A Drosera Operator would supply the `observedGasPrice` via the calldata tail when calling `collect()`:

```bash
# Example: Sending a 50 Gwei (50,000,000,000 Wei) observed gas price.
# 50 Gwei in hex is 0x0000000000000000000000000000000000000000000000000000000000000000 (32 bytes)
# followed by 0x000000000000000000000000000000000000000000000000000000000000000000000000
# The actual value for 50 Gwei is 0x00...000b1a2bc200.
# The `drosera monitor` or a custom off-chain component would be responsible for crafting this call.

# drosera.toml configuration snippet
[traps.gas_price_mismatch_monitor]
address = "0x743A217e7742339faFA7aa309AbF1C315a4E1921"
response_contract = "0xBB2a57ec842ea9441d77Ba8757a3B9f840b35823"
response_function = "handleMismatch(bytes)"
block_sample_size = 3
whitelist = ["0xdA205e23e86721f93e1191749ac4D88489C9c3E8"]
