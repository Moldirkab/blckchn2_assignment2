// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/MyToken.sol";

contract MyTokenFuzzTest is Test {
    MyToken token;

    address moldir = address(1);

    function setUp() public {
        token = new MyToken();
        token.mint(moldir, 1000 ether);
    }

    function testFuzz_Transfer(address to, uint256 amount) public {
        vm.assume(to != address(0));
        vm.assume(to != moldir);
        vm.assume(amount <= 1000 ether);

        vm.prank(moldir);
        token.transfer(to, amount);

        assertEq(token.balanceOf(moldir), 1000 ether - amount);
        assertEq(token.balanceOf(to), amount);
    }

    function testFuzz_TransferPreservesTotalSupply(
        address to,
        uint256 amount
    ) public {
        vm.assume(to != address(0));
        vm.assume(to != moldir);
        vm.assume(amount <= 1000 ether);

        uint256 beforeSupply = token.totalSupply();

        vm.prank(moldir);
        token.transfer(to, amount);

        assertEq(token.totalSupply(), beforeSupply);
    }
}
