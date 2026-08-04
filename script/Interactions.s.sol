// SPDX-License-Indetifier: MIT
pragma solidity ^0.8.19;

import {Script, console} from "forge-std/Script.sol";
import {HelperConfig} from "script/HelperConfig.s.sol";
import{VRFCoordinatorV2Mock} from "@chainlink/contracts/src/v0.8/mocks/VRFCoordinatorV2Mock.sol";

contract CreateSubscription is Script{
        function createSubscriptionUsingConfig() public returns(uint64, address) {
            HelperConfig helperConfig = new HelperConfig();
            address vrfCoordinator = helperConfig.getConfig().vrfCoordinator;
            (uint64 subId, ) = createSubscription(vrfCoordinator);
            return (subId, vrfCoordinator);

        }

        function createSubscription(address vrfCoordinator) public returns(uint64, address) {
            //Create a subscription
            console.log("Creating subscription on VRFCoordinator: ", block.chainid);
            vm.startBroadcast();
            uint64 subId = VRFCoordinatorV2Mock(vrfCoordinator).createSubscription();
            vm.stopBroadcast();

            console.log("Your subscription Id is: ", subId);
            console.log("Please update the subscriptionId in HelperConfig.s.sol");
            return (subId, vrfCoordinator);
        }

        function run() public {
            createSubscriptionUsingConfig();
        }
}

contract fundSubscription is Script{
    uint256 public constant FUND_AMOUNT = 3 ether; //3 LINK
    function fundSubscriptionUsingConfig(uint64 subId) public {
            HelperConfig helperConfig = new HelperConfig();
            address vrfCoordinator = helperConfig.getConfig().vrfCoordinator;
            uint256 subscriptionId = helperConfig.getConfig().subscriptionId;  
    } 
    function run() public{}
}

