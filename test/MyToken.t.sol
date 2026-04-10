// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/MyToken.sol";

contract MyTokenTest is Test {
    MyToken token;

    address moldir = address(1);
    address malika = address(2);
    address merey = address(3);

    function setUp() public {
        token = new MyToken();
        token.mint(moldir, 1000 ether);
    }

    function testMintIncreasesBalance() public {
        token.mint(malika, 500 ether);
        assertEq(token.balanceOf(malika), 500 ether);
    }

    function testMintIncreasesTotalSupply() public {
        uint256 beforeSupply = token.totalSupply();
        token.mint(malika, 500 ether);
        assertEq(token.totalSupply(), beforeSupply + 500 ether);
    }

    function testTransferWorks() public {
        vm.prank(moldir);
        token.transfer(malika, 200 ether);

        assertEq(token.balanceOf(moldir), 800 ether);
        assertEq(token.balanceOf(malika), 200 ether);
    }

    function testTransferRevertsIfInsufficientBalance() public {
        vm.prank(moldir);
        vm.expectRevert("insufficient balance");
        token.transfer(malika, 1001 ether);
    }

    function testTransferRevertsToZeroAddress() public {
        vm.prank(moldir);
        vm.expectRevert("transfer to zero");
        token.transfer(address(0), 100 ether);
    }

    function testApproveWorks() public {
        vm.prank(moldir);
        token.approve(malika, 300 ether);

        assertEq(token.allowance(moldir, malika), 300 ether);
    }

    function testApproveRevertsToZeroAddress() public {
        vm.prank(moldir);
        vm.expectRevert("approve to zero");
        token.approve(address(0), 100 ether);
    }

    function testTransferFromWorks() public {
        vm.prank(moldir);
        token.approve(malika, 300 ether);

        vm.prank(malika);
        token.transferFrom(moldir, merey, 200 ether);

        assertEq(token.balanceOf(moldir), 800 ether);
        assertEq(token.balanceOf(merey), 200 ether);
        assertEq(token.allowance(moldir, malika), 100 ether);
    }

    function testTransferFromRevertsIfInsufficientAllowance() public {
        vm.prank(malika);
        vm.expectRevert("insufficient allowance");
        token.transferFrom(moldir, merey, 100 ether);
    }

    function testTransferFromRevertsIfInsufficientBalance() public {
        vm.prank(moldir);
        token.approve(malika, 2000 ether);

        vm.prank(malika);
        vm.expectRevert("insufficient balance");
        token.transferFrom(moldir, merey, 1500 ether);
    }

    function testMultipleTransfers() public {
        vm.prank(moldir);
        token.transfer(malika, 100 ether);

        vm.prank(moldir);
        token.transfer(merey, 200 ether);

        assertEq(token.balanceOf(moldir), 700 ether);
        assertEq(token.balanceOf(malika), 100 ether);
        assertEq(token.balanceOf(merey), 200 ether);
    }
}
