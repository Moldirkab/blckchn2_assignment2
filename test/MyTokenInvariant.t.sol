// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "forge-std/StdInvariant.sol";
import "../src/MyToken.sol";

contract Handler is Test {
    MyToken token;

    address alice = address(1);
    address bob = address(2);
    address charlie = address(3);

    address[] users;

    constructor(MyToken _token) {
        token = _token;
        users.push(alice);
        users.push(bob);
        users.push(charlie);
    }

    function transfer(uint256 fromSeed, uint256 toSeed, uint256 amount) public {
        address from = users[fromSeed % users.length];
        address to = users[toSeed % users.length];

        vm.assume(from != to);

        uint256 balance = token.balanceOf(from);
        if (balance == 0) return;

        amount = amount % (balance + 1);

        vm.prank(from);
        token.transfer(to, amount);
    }
}

contract MyTokenInvariantTest is StdInvariant, Test {
    MyToken token;
    Handler handler;

    address moldir = address(1);
    address malika = address(2);
    address merey = address(3);

    function setUp() public {
        token = new MyToken();

        token.mint(moldir, 1000 ether);
        token.mint(malika, 500 ether);
        token.mint(merey, 200 ether);

        handler = new Handler(token);
        targetContract(address(handler));
    }

    function invariant_TotalSupplyNeverChangesAfterTransfers() public view {
        assertEq(token.totalSupply(), 1700 ether);
    }

    function invariant_NoAddressHasMoreThanTotalSupply() public view {
        assertLe(token.balanceOf(moldir), token.totalSupply());
        assertLe(token.balanceOf(malika), token.totalSupply());
        assertLe(token.balanceOf(merey), token.totalSupply());
    }
}
