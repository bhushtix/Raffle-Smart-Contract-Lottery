//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test, console} from "forge-std/Test.sol";
import {DeployRaffle} from "../../script/DeployRaffle.s.sol";
import {CreateSubscription, FundSubscription} from "../../script/Interactions.s.sol";
import {Raffle} from "../../src/Raffle.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";

contract InteractionsTest is Test {
    Raffle raffle;
    HelperConfig helperConfig;

    address vrfCoordinator;
    uint256 subId;
    address link;
    address account;

    function setUp() public {
        DeployRaffle deployer = new DeployRaffle();
        (raffle, helperConfig) = deployer.deployContract();
        HelperConfig.NetworkConfig memory config = helperConfig.getConfig();
        vrfCoordinator = config.vrfCoordinator;
        subId = config.subscriptionId;
        link = config.link;
        account = config.account;
    }

    //Testing that CreateSubscription script create a valid subscription and returns a valid subscriptionId

    function testIfCreateSubscriptionWorks() public {
        CreateSubscription createSub = new CreateSubscription();
        (uint256 newSubId, address returnedCoordinator) = createSub.createSubscription(vrfCoordinator, account);
        assertGt(newSubId, 0);
        assertEq(returnedCoordinator, vrfCoordinator);
    }

    function testFundSubscriptionWorks() public {
    // 1. Create a fresh, valid subscription ID first
    CreateSubscription createSub = new CreateSubscription();
    (uint256 newSubId, ) = createSub.createSubscription(vrfCoordinator, account);

    // 2. Fund the newly created non-zero subscription ID
    FundSubscription fundSub = new FundSubscription();
    fundSub.fundSubscription(vrfCoordinator, newSubId, link, account);
}

    //Test complete deploy flow end to end
    function testFullDeployAndRaffleInitialization() public view{
        assert(address(raffle) != address(0));
        assertEq(uint256(raffle.getRaffleState()), 0); //RaffleState.OPEN


    }
}