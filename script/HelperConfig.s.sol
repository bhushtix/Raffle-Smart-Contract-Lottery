// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script} from "forge-std/Script.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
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
        uint256 subscriptionId;
        uint32 callbackGasLimit;
        address link;
        address account;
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
        entranceFee: 0.01 ether,
        interval: 30,
        vrfCoordinator: 0x9DdfaCa8183c41ad55329BdeeD9F6A8d53168B1B, // Official Sepolia VRF v2.5 Coordinator
        gasLane: 0x787d74caea10b2b357790d5b5247c2f63d1d91572a9846f780606e4d953677ae, // 500 gwei Key Hash
        subscriptionId: 82631753550564948410274831301877694239630497188547731757382203644043596657243,
        callbackGasLimit: 500000,
        link: 0x779877A7B0D9E8603169DdbD7836e478b4624789, // Official Sepolia LINK Token
        account: 0xF70043dE975f9C7D921845455Dc94a68edd325d1
    });
}

    function getOrCreateAnvilEthConfig() public returns (NetworkConfig memory) {
    // 1. Return early if we already created it
    if (localNetworkConfig.vrfCoordinator != address(0)) {
        return localNetworkConfig;
    }

    // 2. Deploy Mock VRF Coordinator for Anvil
    vm.startBroadcast();
    VRFCoordinatorV2_5Mock vrfCoordinatorMock = new VRFCoordinatorV2_5Mock(
        MOCK_BASE_FEE,
        MOCK_GAS_PRICE_LINK,
        MOCK_WEI_PER_UINT_LINK
    );
    LinkToken linkToken = new LinkToken();
    vm.stopBroadcast();

    // 3. Assign real values to localNetworkConfig (entranceFee must be 0.01 ether!)
    localNetworkConfig = NetworkConfig({
        entranceFee: 0.01 ether,
        interval: 30,
        vrfCoordinator: address(vrfCoordinatorMock),
        gasLane: 0x474e34a077df58807dbe9c96d3c009b23b3c6d0cce433e59bbf5b34f823bc56c,
        subscriptionId: 82631753550564948410274831301877694239630497188547731757382203644043596657243,
        callbackGasLimit: 500000,
        link: address(linkToken),
        account: 0x1804c8AB1F12E6bbf3894d4083f33e07309d1f38
        
    });

    // 4. Return the config (THIS CLEARS WARNING 6321 & 2018!)
    return localNetworkConfig;
}

        //create a mock vrf coordinator
        //create a subscription
        //fund the subscription
        //return the config

    }

   
