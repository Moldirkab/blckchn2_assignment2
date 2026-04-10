// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract LendingPool {
    IERC20 public collateralToken;
    IERC20 public debtToken;

    uint256 public constant LTV = 75; // 75%
    uint256 public constant LIQ_THRESHOLD = 75;
    uint256 public interestRate = 5; // 5% per year

    struct Position {
        uint256 collateral;
        uint256 debt;
        uint256 lastUpdate;
    }

    mapping(address => Position) public positions;

    constructor(address _collateral, address _debt) {
        collateralToken = IERC20(_collateral);
        debtToken = IERC20(_debt);
    }

    function deposit(uint256 amount) external {
        require(amount > 0, "zero");

        collateralToken.transferFrom(msg.sender, address(this), amount);

        positions[msg.sender].collateral += amount;
    }

    function borrow(uint256 amount) external {
        Position storage p = positions[msg.sender];
        require(p.collateral > 0, "no collateral");

        _accrue(msg.sender);

        uint256 maxBorrow = (p.collateral * LTV) / 100;
        require(p.debt + amount <= maxBorrow, "exceeds LTV");

        p.debt += amount;

        debtToken.transfer(msg.sender, amount);
    }

    function repay(uint256 amount) external {
        Position storage p = positions[msg.sender];
        require(p.debt > 0, "no debt");

        _accrue(msg.sender);

        uint256 pay = amount > p.debt ? p.debt : amount;

        debtToken.transferFrom(msg.sender, address(this), pay);

        p.debt -= pay;
    }

    function withdraw(uint256 amount) external {
        Position storage p = positions[msg.sender];
        require(p.collateral >= amount, "not enough");

        _accrue(msg.sender);

        uint256 newCollateral = p.collateral - amount;

        if (p.debt > 0) {
            uint256 hf = (newCollateral * LIQ_THRESHOLD) / p.debt;
            require(hf > 100, "HF < 1");
        }

        p.collateral = newCollateral;

        collateralToken.transfer(msg.sender, amount);
    }

    function liquidate(address user, uint256 repayAmount) external {
        Position storage p = positions[user];

        _accrue(user);

        uint256 hf = (p.collateral * LIQ_THRESHOLD) / p.debt;
        require(hf < 100, "healthy");

        uint256 pay = repayAmount > p.debt ? p.debt : repayAmount;

        debtToken.transferFrom(msg.sender, address(this), pay);

        uint256 reward = (pay * 110) / 100; // 10% bonus

        if (reward > p.collateral) {
            reward = p.collateral;
        }

        p.debt -= pay;
        p.collateral -= reward;

        collateralToken.transfer(msg.sender, reward);
    }

    function _accrue(address user) internal {
        Position storage p = positions[user];

        if (p.debt == 0) {
            p.lastUpdate = block.timestamp;
            return;
        }

        uint256 time = block.timestamp - p.lastUpdate;

        uint256 interest = (p.debt * interestRate * time) / (365 days * 100);

        p.debt += interest;
        p.lastUpdate = block.timestamp;
    }
}
