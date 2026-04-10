// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/LendingPool.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockToken is ERC20 {
    constructor(string memory name) ERC20(name, name) {
        _mint(msg.sender, 1_000_000 ether);
    }
}

contract LendingPoolTest is Test {
    MockToken col;
    MockToken debt;
    LendingPool pool;

    address user = address(1);
    address liquidator = address(2);

    function setUp() public {
        col = new MockToken("COL");
        debt = new MockToken("DEBT");

        pool = new LendingPool(address(col), address(debt));

        // give tokens
        col.transfer(user, 1000 ether);
        debt.transfer(address(pool), 1000 ether);
        debt.transfer(liquidator, 500 ether);

        vm.startPrank(user);
        col.approve(address(pool), type(uint256).max);
        debt.approve(address(pool), type(uint256).max);
        vm.stopPrank();

        vm.startPrank(liquidator);
        debt.approve(address(pool), type(uint256).max);
        vm.stopPrank();
    }

    function testDeposit() public {
        vm.prank(user);
        pool.deposit(100 ether);
    }

    function testBorrow() public {
        vm.startPrank(user);
        pool.deposit(100 ether);
        pool.borrow(50 ether);
        vm.stopPrank();
    }

    function testBorrowExceeds() public {
        vm.startPrank(user);
        pool.deposit(100 ether);
        vm.expectRevert("exceeds LTV");
        pool.borrow(80 ether);
        vm.stopPrank();
    }

    function testBorrowWithoutCollateral() public {
        vm.prank(user);
        vm.expectRevert("no collateral");
        pool.borrow(10 ether);
    }

    function testRepay() public {
        vm.startPrank(user);
        pool.deposit(100 ether);
        pool.borrow(50 ether);
        pool.repay(20 ether);
        vm.stopPrank();
    }

    function testFullRepay() public {
        vm.startPrank(user);
        pool.deposit(100 ether);
        pool.borrow(50 ether);
        pool.repay(50 ether);
        vm.stopPrank();
    }

    function testWithdraw() public {
        vm.startPrank(user);
        pool.deposit(100 ether);
        pool.withdraw(50 ether);
        vm.stopPrank();
    }

    function testWithdrawFailsWithDebt() public {
        vm.startPrank(user);
        pool.deposit(100 ether);
        pool.borrow(70 ether);

        vm.expectRevert("HF < 1");
        pool.withdraw(50 ether);

        vm.stopPrank();
    }

    function testInterest() public {
        vm.startPrank(user);
        pool.deposit(100 ether);
        pool.borrow(50 ether);

        vm.warp(block.timestamp + 365 days);

        pool.repay(1 ether);
        vm.stopPrank();
    }

    function testLiquidation() public {
        vm.startPrank(user);
        pool.deposit(100 ether);
        pool.borrow(75 ether);
        vm.stopPrank();

        vm.warp(block.timestamp + 365 days);

        vm.prank(liquidator);
        pool.liquidate(user, 20 ether);
    }
}
