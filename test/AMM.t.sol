// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/AMM.sol";
import "../src/TokenA.sol";
import "../src/TokenB.sol";

contract AMMTest is Test {
    TokenA tokenA;
    TokenB tokenB;
    AMM amm;

    address user = address(1);

    function setUp() public {
        tokenA = new TokenA();
        tokenB = new TokenB();
        amm = new AMM(address(tokenA), address(tokenB));

        tokenA.transfer(user, 1000 ether);
        tokenB.transfer(user, 1000 ether);

        vm.startPrank(user);
        tokenA.approve(address(amm), type(uint256).max);
        tokenB.approve(address(amm), type(uint256).max);
        vm.stopPrank();
    }

    function testAddLiquidityFirstTime() public {
        vm.startPrank(user);
        amm.addLiquidity(100 ether, 100 ether);
        assertEq(amm.reserveA(), 100 ether);
        assertEq(amm.reserveB(), 100 ether);
        vm.stopPrank();
    }

    function testAddLiquiditySecondProvider() public {
        vm.startPrank(user);
        amm.addLiquidity(100 ether, 100 ether);
        amm.addLiquidity(50 ether, 50 ether);
        assertEq(amm.reserveA(), 150 ether);
        assertEq(amm.reserveB(), 150 ether);
        vm.stopPrank();
    }

    function testRemoveLiquidityFull() public {
        vm.startPrank(user);
        amm.addLiquidity(100 ether, 100 ether);
        uint256 shares = amm.lpToken().balanceOf(user);
        amm.removeLiquidity(shares);
        assertEq(amm.reserveA(), 0);
        assertEq(amm.reserveB(), 0);
        vm.stopPrank();
    }

    function testPartialRemoveLiquidity() public {
        vm.startPrank(user);
        amm.addLiquidity(100 ether, 100 ether);
        uint256 shares = amm.lpToken().balanceOf(user);
        amm.removeLiquidity(shares / 2);
        assertGt(amm.reserveA(), 0);
        assertGt(amm.reserveB(), 0);
        vm.stopPrank();
    }

    function testSwapAtoB() public {
        vm.startPrank(user);
        amm.addLiquidity(100 ether, 100 ether);

        uint256 aBefore = tokenA.balanceOf(user);
        uint256 bBefore = tokenB.balanceOf(user);

        amm.swap(address(tokenA), 10 ether, 0);

        uint256 aAfter = tokenA.balanceOf(user);
        uint256 bAfter = tokenB.balanceOf(user);

        assertEq(aAfter, aBefore - 10 ether);
        assertGt(bAfter, bBefore);

        vm.stopPrank();
    }

    function testSwapBtoA() public {
        vm.startPrank(user);
        amm.addLiquidity(100 ether, 100 ether);

        uint256 aBefore = tokenA.balanceOf(user);
        uint256 bBefore = tokenB.balanceOf(user);

        amm.swap(address(tokenB), 10 ether, 0);

        uint256 aAfter = tokenA.balanceOf(user);
        uint256 bAfter = tokenB.balanceOf(user);

        assertGt(aAfter, aBefore);
        assertEq(bAfter, bBefore - 10 ether);

        vm.stopPrank();
    }

    function testSlippageReverts() public {
        vm.startPrank(user);
        amm.addLiquidity(100 ether, 100 ether);
        vm.expectRevert();
        amm.swap(address(tokenA), 10 ether, 100 ether);
        vm.stopPrank();
    }

    function testKInvariant() public {
        vm.startPrank(user);
        amm.addLiquidity(100 ether, 100 ether);

        uint256 kBefore = amm.reserveA() * amm.reserveB();

        amm.swap(address(tokenA), 10 ether, 0);

        uint256 kAfter = amm.reserveA() * amm.reserveB();

        assertGe(kAfter, kBefore);
        vm.stopPrank();
    }

    function testZeroAmountReverts() public {
        vm.startPrank(user);
        vm.expectRevert();
        amm.addLiquidity(0, 0);
        vm.stopPrank();
    }

    function testSwapZeroReverts() public {
        vm.startPrank(user);
        amm.addLiquidity(100 ether, 100 ether);
        vm.expectRevert();
        amm.swap(address(tokenA), 0, 0);
        vm.stopPrank();
    }

    function testInvalidTokenReverts() public {
        vm.startPrank(user);
        amm.addLiquidity(100 ether, 100 ether);
        vm.expectRevert();
        amm.swap(address(0x123), 10 ether, 0);
        vm.stopPrank();
    }

    function testLargeSwapImpact() public {
        vm.startPrank(user);
        amm.addLiquidity(100 ether, 100 ether);
        amm.swap(address(tokenA), 90 ether, 0);
        assertLt(amm.reserveB(), 100 ether);
        vm.stopPrank();
    }

    function testLPTokenMinted() public {
        vm.startPrank(user);
        amm.addLiquidity(100 ether, 100 ether);
        uint256 balance = amm.lpToken().balanceOf(user);
        assertGt(balance, 0);
        vm.stopPrank();
    }

    function testGetAmountOut() public view {
        uint256 out = amm.getAmountOut(10 ether, 100 ether, 100 ether);
        assertGt(out, 0);
    }

    function testMultipleSwaps() public {
        vm.startPrank(user);
        amm.addLiquidity(100 ether, 100 ether);
        amm.swap(address(tokenA), 10 ether, 0);
        amm.swap(address(tokenB), 5 ether, 0);
        amm.swap(address(tokenA), 2 ether, 0);
        assertGt(amm.reserveA(), 0);
        assertGt(amm.reserveB(), 0);
        vm.stopPrank();
    }
}
