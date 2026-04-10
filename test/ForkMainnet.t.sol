// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
}
interface IUniswapV2Router02 {
    function WETH() external pure returns (address);
    function getAmountsOut(
        uint amountIn,
        address[] calldata path
    ) external view returns (uint[] memory amounts);
    function swapExactETHForTokens(
        uint amountOutMin,
        address[] calldata path,
        address to,
        uint deadline
    ) external payable returns (uint[] memory amounts);
}
contract ForkMainnetTest is Test {
    address constant USDC = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;
    address constant UNISWAP_V2_ROUTER =
        0x7a250d5630B4cF539739dF2C5dAcb4c659F2488D;
    uint256 forkId;
    function setUp() public {
        string memory rpcUrl = vm.envString("MAINNET_RPC_URL");
        forkId = vm.createSelectFork(rpcUrl, 22000000);
    }
    function testReadUSDCTotalSupply() public view {
        uint256 supply = IERC20(USDC).totalSupply();
        assertGt(supply, 0, "USDC total supply should be > 0");
    }
    function testSimulateUniswapV2Swap_ETH_to_USDC() public {
        IUniswapV2Router02 router = IUniswapV2Router02(UNISWAP_V2_ROUTER);
        address[] memory path = new address[](2);
        path[0] = router.WETH();
        path[1] = USDC;
        uint256 amountIn = 0.1 ether;
        uint[] memory quotedAmounts = router.getAmountsOut(amountIn, path);
        uint256 expectedOut = quotedAmounts[1];
        address user = makeAddr("user");
        vm.deal(user, 1 ether);
        vm.startPrank(user);
        uint256 usdcBefore = IERC20(USDC).balanceOf(user);
        router.swapExactETHForTokens{value: amountIn}(
            0,
            path,
            user,
            block.timestamp + 1 hours
        );
        uint256 usdcAfter = IERC20(USDC).balanceOf(user);
        vm.stopPrank();
        assertGt(usdcAfter, usdcBefore, "user should receive USDC");
        assertApproxEqAbs(usdcAfter - usdcBefore, expectedOut, 5_000_000);
    }
    function testRollForkChangesBlockNumber() public {
        uint256 oldBlock = block.number;
        vm.rollFork(oldBlock + 10);
        assertEq(block.number, oldBlock + 10);
    }
}
