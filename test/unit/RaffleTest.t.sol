// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {DeployRaffle} from "../../script/DeployRaffle.s.sol";
import {Raffle} from "../../src/Raffle.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";

contract RaffleTest is Test {
        Raffle public raffle;
        HelperConfig public helperConfig;

        uint256 entranceFee;
        uint256 interval;
        address vrfCoordinator;
        bytes32 gasLane;
        uint64 subscriptionId;
        uint32 callbackGasLimit;

        address public PLAYER = makeAddr("player");
        uint256 public constant STARTING_USER_BALANCE = 10 ether;

            /*Events*/
        event EntryInRaffle(address indexed player);
        event WinnerPicked(address indexed winner);


    function setUp() external {
        DeployRaffle deployer = new DeployRaffle();
        (raffle, helperConfig) = deployer.deployContract();
        HelperConfig.NetworkConfig memory config = helperConfig.getConfig();
        entranceFee = config.entranceFee;
        interval = config.interval;
        vrfCoordinator = config.vrfCoordinator;
        gasLane = config.gasLane;
        callbackGasLimit = config.callbackGasLimit;
        subscriptionId = config.subscriptionId;
        vm.deal(PLAYER, STARTING_USER_BALANCE);
    }

    function testRaffleInitializesInOpenState() public view {
        assert (raffle.getRaffleState() == Raffle.RaffleState.OPEN);
    }

    /*//////////////////////////////////////////////////////////////
                            ENTER RAFFLE
    //////////////////////////////////////////////////////////////*/
    function testIfRaffleRevertsWhenYouDontPayEnough() public {
        //Arrange
        vm.prank(PLAYER);
        //Act/Assert
        vm.expectRevert(Raffle.Raffle__SendMoreEthToEnterRaffle.selector);
        raffle.enterRaffle();        

    }

    /*//////////////////////////////////////////////////////////////
                            CHECK IF PLAYER ADDED
    //////////////////////////////////////////////////////////////*/

    function testToCheckIfPlayerIsAddedToPlayersArray() public {
        //Arrange
        vm.prank(PLAYER);
        //Act
        raffle.enterRaffle{value: entranceFee}();
        //assert
        address playerRecorded = raffle.getPlayer(0);
        assert(playerRecorded == PLAYER);
    }

    function testIfEnteringRaffleEmitsEvent() public {
        //Arrange
        vm.prank(PLAYER);
        //Act 
        vm.expectEmit(true, false, false, false, address(raffle));
        emit EntryInRaffle(PLAYER);
        //assert
        raffle.enterRaffle{value: entranceFee}();

    }

    function testPlayerCantEnterWhileRaffleIsBeingCalculated() public {
        //Arrange
        vm.prank(PLAYER);
        raffle.enterRaffle{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1); //We add interval and +1 to make sure we are past the interval
        vm.roll(block.number + 1); //This is to make sure we are in the next block
        raffle.performUpkeep(""); //This will change the state of the raffle to CALCULATING

        //Act/Assert 
        vm.expectRevert(Raffle.Raffle__RaffleNotOpen.selector); //Check if it reverts when the raffle is calculating
        vm.prank(PLAYER);
        raffle.enterRaffle{value: entranceFee}();

    }
}