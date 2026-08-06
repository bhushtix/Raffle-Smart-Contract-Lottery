// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script, console} from "forge-std/Script.sol";
import {HelperConfig, CodeConstants} from "script/HelperConfig.s.sol";
import{VRFCoordinatorV2Mock} from "@chainlink/contracts/src/v0.8/mocks/VRFCoordinatorV2Mock.sol";
import{LinkToken} from "../test/mocks/LinkToken.sol";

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

contract FundSubscription is Script, CodeConstants {
    uint96 public constant FUND_AMOUNT = 3 ether; //3 LINK
    function fundSubscriptionUsingConfig() public {
            HelperConfig helperConfig = new HelperConfig();
            address vrfCoordinator = helperConfig.getConfig().vrfCoordinator;
            uint64 subscriptionId = helperConfig.getConfig().subscriptionId;  
            address linkToken = helperConfig.getConfig().link;
            fundSubscription(vrfCoordinator, subscriptionId, linkToken);
    } 
    function fundSubscription(
        address vrfCoordinator,
        uint64 subId,
        address linkToken
    ) public {
        console.log("Funding subscription: ", subId);
        console.log("Using vrfCoordinator: ", vrfCoordinator);
        console.log("On ChainID: ", block.chainid);

        if (block.chainid == 31337) {
            vm.startBroadcast();
            VRFCoordinatorV2Mock(vrfCoordinator).fundSubscription(subId, FUND_AMOUNT);
            vm.stopBroadcast();
        } else {
            vm.startBroadcast();
            LinkToken(linkToken).transferAndCall(vrfCoordinator, FUND_AMOUNT, abi.encode(subId));
            vm.stopBroadcast();
        }
    }

    function run() public {
        fundSubscriptionUsingConfig();
    }
}

