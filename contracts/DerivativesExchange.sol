// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ZamaEthereumConfig} from "@fhevm/solidity/config/ZamaConfig.sol";
import {FHE} from "@fhevm/solidity/lib/FHE.sol";
import {euint64} from "@fhevm/solidity/lib/FHE.sol";

// derivatives trading with encrypted positions
contract DerivativesExchange is ZamaEthereumConfig {
    using FHE for euint64;
    
    struct Position {
        address trader;
        address underlying;
        euint64 size;
        euint64 entryPrice;
        euint64 currentPrice;
        bool isLong;
        uint256 openedAt;
    }
    
    mapping(address => mapping(uint256 => Position)) public positions;
    mapping(address => uint256) public positionCount;
    mapping(address => euint64) public margins;  // trader => margin
    
    event PositionOpened(address indexed trader, uint256 indexed positionId);
    event PositionClosed(address indexed trader, uint256 indexed positionId);
    
    // open position
    function openPosition(
        address underlying,
        euint64 encryptedSize,
        euint64 encryptedEntryPrice,
        euint64 encryptedMargin,
        bool isLong
    ) external returns (uint256 positionId) {
        positionId = positionCount[msg.sender]++;
        
        positions[msg.sender][positionId] = Position({
            trader: msg.sender,
            underlying: underlying,
            size: encryptedSize,
            entryPrice: encryptedEntryPrice,
            currentPrice: encryptedEntryPrice,
            isLong: isLong,
            openedAt: block.timestamp
        });
        
        margins[msg.sender] = margins[msg.sender].add(encryptedMargin);
        
        emit PositionOpened(msg.sender, positionId);
    }
    
    // calculate P&L (on encrypted values)
    function calculatePnL(address trader, uint256 positionId) 
        external 
        returns (euint64) 
    {
        Position storage pos = positions[trader][positionId];
        
        // P&L = (currentPrice - entryPrice) * size for long
        // or (entryPrice - currentPrice) * size for short
        // Note: FHE arithmetic operations
        if (pos.isLong) {
            euint64 diff = FHE.sub(pos.currentPrice, pos.entryPrice);
            return FHE.mul(diff, pos.size);
        } else {
            euint64 diff = FHE.sub(pos.entryPrice, pos.currentPrice);
            return FHE.mul(diff, pos.size);
        }
    }
    
    // close position
    function closePosition(uint256 positionId) external {
        Position storage pos = positions[msg.sender][positionId];
        require(pos.trader == msg.sender, "Not your position");
        
        // calculate final P&L and update margin
        // liquidation logic would go here
        
        emit PositionClosed(msg.sender, positionId);
    }
}

