// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "forge-std/console.sol";
import "../src/GasPriceMismatchTrap.sol";
import "../src/GasPriceMismatchResponse.sol";

/// @title Deployment Script for Drosera Gas Price Mismatch Trap + Response System
contract DeployGasPriceMismatchSystem is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        console.log("Deploying from:", deployer);
        console.log("Balance:", deployer.balance);

        vm.startBroadcast(deployerPrivateKey);

        // 1. Deploy the Response Contract
        GasPriceMismatchResponse response = new GasPriceMismatchResponse();
        console.log("Response Contract:", address(response));
        
        // 2. Deploy the Trap Contract
        GasPriceMismatchTrap trap = new GasPriceMismatchTrap();
        console.log("Trap Contract:", address(trap));

        // NOTE: Authorization must be done separately via setOperator for the EOA,
        // so we remove the automatic setTrap call.

        vm.stopBroadcast();

        console.log("\n=== DEPLOYMENT SUMMARY ===");
        console.log("Trap Contract:", address(trap));
        console.log("Response Contract:", address(response));
        console.log("Owner:", deployer);
    }
}
