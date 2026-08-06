// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script} from "forge-std/Script.sol";
import {VRFCoordinatorV2Mock} from "@chainlink/contracts/src/v0.8/mocks/VRFCoordinatorV2Mock.sol"; 
import {LinkToken} from "../test/mocks/LinkToken.sol";

abstract contract CodeConstants {
    uint96 public constant MOCK_BASE_FEE = 0.25 ether;
    uint96 public constant MOCK_GAS_PRICE_LINK = 1e9;
    int256 public constant MOCK_WEI_PER_UINT_LINK = 4e15;
    uint256 public constant ETH_SEPOLIA_CHAIN_ID = 11155111;
    uint256 public constant LOCAL_CHAIN_ID = 31337;
}
contract HelperConfig is CodeConstants, Script{
    error HelperConfig__InvalidChainId();
    struct NetworkConfig {
        uint256 entranceFee;
        uint256 interval;
        address vrfCoordinator;
        bytes32 gasLane;
        uint64 subscriptionId;
        uint32 callbackGasLimit;
        address link;
    }

    NetworkConfig public localNetworkConfig;
    mapping(uint256 => NetworkConfig) public networkConfigs;

    constructor() {
        networkConfigs[ETH_SEPOLIA_CHAIN_ID] = getSepoliaEthConfig();
    }

    function getConfigByChainId(uint256 chainId) public returns(NetworkConfig memory) {
        if(networkConfigs[chainId].vrfCoordinator != address(0)) {
            return networkConfigs[chainId];
        }

        else if(chainId == LOCAL_CHAIN_ID) {
            return getOrCreateAnvilEthConfig();
        }

        else {
            revert HelperConfig__InvalidChainId();
        } 
    }

    function getConfig() public returns(NetworkConfig memory) {
        return getConfigByChainId(block.chainid);
    }
 
    function getSepoliaEthConfig() public pure returns (NetworkConfig memory) {
        return NetworkConfig({
            entranceFee: 0.01 ether, //1e16
            interval: 30, //30 seconds
            vrfCoordinator: 0x02667f44a6a44E4BDddCF80e724512Ad3426B17d,
            gasLane: 0xc3d5bc4d5600fa71f7a50b9ad841f14f24f9ca4236fd00bdb5fda56b052b28a4,
            callbackGasLimit: 500000,
            subscriptionId: 0,
            link: 0x779877A7B0D9E8603169DdbD7836e478b4624789

        });
    }

    function getOrCreateAnvilEthConfig() public returns (NetworkConfig memory) {
    // 1. Return early if we already created it
    if (localNetworkConfig.vrfCoordinator != address(0)) {
        return localNetworkConfig;
    }

    // 2. Deploy Mock VRF Coordinator for Anvil
    vm.startBroadcast();
    VRFCoordinatorV2Mock vrfCoordinatorMock = new VRFCoordinatorV2Mock(
        MOCK_BASE_FEE,
        MOCK_GAS_PRICE_LINK
    );
    LinkToken linkToken = new LinkToken();
    vm.stopBroadcast();

    // 3. Assign real values to localNetworkConfig (entranceFee must be 0.01 ether!)
    localNetworkConfig = NetworkConfig({
        entranceFee: 0.01 ether,
        interval: 30,
        vrfCoordinator: address(vrfCoordinatorMock),
        gasLane: 0x474e34a077df58807dbe9c96d3c009b23b3c6d0cce433e59bbf5b34f823bc56c,
        callbackGasLimit: 500000,
        subscriptionId: 0,
        link: address(linkToken)
        
    });

    // 4. Return the config (THIS CLEARS WARNING 6321 & 2018!)
    return localNetworkConfig;
}

        //create a mock vrf coordinator
        //create a subscription
        //fund the subscription
        //return the config

    }

   
