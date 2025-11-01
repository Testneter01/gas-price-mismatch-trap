// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title GasPriceMismatchResponse
/// @notice Handles anomaly alerts from the trap;
/// only accepts calls from authorized Drosera Operators (EOAs)
contract GasPriceMismatchResponse {
    // ========= STATE =========
    address public owner;
    // CRITICAL FIX: Mapping now tracks authorized EOAs/Operators, not the trap contract
    mapping(address => bool) public authorizedOperators;

    uint256 public totalAnomaliesHandled;
    uint256 public lastAnomalyBlock;
    uint256 public lastAnomalyTimestamp;
    
    // CRITICAL: Must be updated in GasPriceMismatchTrap too
    string constant DISCORD_NAME = "defiengr05";

    struct AnomalyRecord {
        string discordName;
        uint256 baseFee;
        uint256 gasPrice;
        uint256 ratio;
        uint256 blockNumber;
        uint256 timestamp;
        uint256 recordId;
    }

    mapping(uint256 => AnomalyRecord) public anomalyHistory;
    
    // ========= EVENTS =========
    // Event name updated for clarity: we authorize an operator EOA
    event OperatorAuthorized(address indexed operator, bool status);
    
    event MismatchHandled(
        string indexed discordName,
        uint256 baseFee,
        uint256 gasPrice,
        uint256 ratio,
        uint256 indexed blockNumber,
        uint256 timestamp
    );
    
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    // ========= MODIFIERS =========
    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    // CRITICAL FIX: Only authorized Operator can call (not the trap contract)
    modifier onlyOperator() {
        require(authorizedOperators[msg.sender], "Not authorized operator");
        _;
    }

    // ========= CONSTRUCTOR =========
    // CRITICAL: No constructor arguments required
    constructor() {
        owner = msg.sender;
    }

    // ========= ADMIN =========
    // Function name and internal state updated to manage Operator EOAs
    function setOperator(address operator, bool status) external onlyOwner {
        require(operator != address(0), "Invalid operator address");
        authorizedOperators[operator] = status;
        emit OperatorAuthorized(operator, status);
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "Invalid new owner");
        address oldOwner = owner;
        owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    // ========= CORE =========
    // Modifier changed to onlyOperator
    function handleMismatch(bytes calldata data) external onlyOperator {
        (
            string memory discordName,
            uint256 baseFee,
            uint256 gasPrice,
            uint256 ratio,
            uint256 blockNumber,
            uint256 timestamp
        ) = abi.decode(data, (string, uint256, uint256, uint256, uint256, uint256));
        
        // Basic checks on decoded data
        require(bytes(discordName).length > 0, "Invalid discord name");
        require(blockNumber > 0, "Invalid block number");

        uint256 recordId = totalAnomaliesHandled;
        anomalyHistory[recordId] = AnomalyRecord({
            discordName: discordName,
            baseFee: baseFee,
            gasPrice: gasPrice,
            ratio: ratio,
            blockNumber: blockNumber,
            timestamp: timestamp,
            recordId: recordId
        });

        totalAnomaliesHandled++;
        lastAnomalyBlock = blockNumber;
        lastAnomalyTimestamp = timestamp;

        emit MismatchHandled(discordName, baseFee, gasPrice, ratio, blockNumber, timestamp);
    }

    // ========= VIEWS =========
    function getAnomalyRecord(uint256 recordId) external view returns (AnomalyRecord memory) {
        require(recordId < totalAnomaliesHandled, "Invalid record ID");
        return anomalyHistory[recordId];
    }

    function getRecentAnomalies(uint256 count) external view returns (AnomalyRecord[] memory) {
        if (count > totalAnomaliesHandled) count = totalAnomaliesHandled;
        if (count > 100) count = 100;

        AnomalyRecord[] memory records = new AnomalyRecord[](count);
        for (uint256 i = 0; i < count; i++) {
            records[i] = anomalyHistory[totalAnomaliesHandled - 1 - i];
        }
        return records;
    }

    function getStats() external view returns (uint256 total, uint256 lastBlock, uint256 lastTime) {
        return (totalAnomaliesHandled, lastAnomalyBlock, lastAnomalyTimestamp);
    }

    function isOperatorAuthorized(address operator) external view returns (bool) {
        return authorizedOperators[operator];
    }
}
