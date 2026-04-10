// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/AMM.sol";
import "../src/TokenA.sol";
import "../src/TokenB.sol";

contract AMMFuzzTest is Test {
    TokenA tokenA;
    TokenB tokenB;
    AMM amm;

    function setUp() public {
        tokenA = new TokenA();
        tokenB = new TokenB();
        amm = new AMM(address(tokenA), address(tokenB));

        tokenA.approve(address(amm), type(uint256).max);
        tokenB.approve(address(amm), type(uint256).max);

        amm.addLiquidity(100 ether, 100 ether);
    }

    function testFuzzSwap(uint256 amount) public {
        vm.assume(amount > 1e6 && amount < 50 ether);

        amm.swap(address(tokenA), amount, 0);
    }
}
