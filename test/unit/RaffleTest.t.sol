// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test, Vm} from "forge-std/Test.sol";
import {DeployRaffle} from "../../script/DeployRaffle.s.sol";
import {Raffle} from "../../src/Raffle.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";
import {VRFCoordinatorV2Mock} from "@chainlink/contracts/src/v0.8/mocks/VRFCoordinatorV2Mock.sol";
import { VRFCoordinatorV2_5Mock } from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import {CodeConstants} from "../../script/HelperConfig.s.sol";

contract RaffleTest is CodeConstants, Test {
        Raffle public raffle;
        HelperConfig public helperConfig;

        uint256 entranceFee;
        uint256 interval;
        address vrfCoordinator;
        bytes32 gasLane;
        uint256 subscriptionId;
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

    /*//////////////////////////////////////////////////////////////
                            CHECK UPKEEP
    //////////////////////////////////////////////////////////////*/
    function testCheckUpkeepReturnsFalseIfItHasNoBalance() public {
        //Arrange
        vm.warp(block.timestamp + interval + 1); //We add interval and +1 to make sure we are past the interval
        vm.roll(block.number + 1);

        //Act
        (bool upkeepNeeded, ) = raffle.checkUpkeep("");

        //assert
        assert(!upkeepNeeded);
    }

    modifier raffleEntered() {
        vm.prank(PLAYER);
        raffle.enterRaffle{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1); //We add interval and +1 to make sure we are past the interval
        vm.roll(block.number + 1); //This is to make sure we are in the next block
        _;
    }

    function testCheckUpkeepReturnsFalseIfRaffleIsntOpen() public {
        vm.prank(PLAYER);
        raffle.enterRaffle{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1); //We add interval and +1 to make sure we are past the interval
        vm.roll(block.number + 1); //This is to make sure we are in the next block
        raffle.performUpkeep("");

        //Act 
        (bool upkeepNeeded, ) = raffle.checkUpkeep("");

        //Assert 
        assert(!upkeepNeeded);
    }

    function testPerformUpkeepRevertsIfCheckUpkeepIsFalse() public {
    // Arrange
    uint256 currentBalance = 0;
    uint256 numPlayers = 0;
    uint256 raffleState = 0; // OPEN = 0

    // Act / Assert
    vm.expectRevert(
        abi.encodeWithSelector(
            Raffle.Raffle__UpkeepNotNeeded.selector,
            currentBalance,
            numPlayers,
            raffleState
        )
    );
    raffle.performUpkeep("");
}
    
    function testPerformUpkeepCanOnlyRunIfCheckUpkeepIsTrue() public {
        vm.prank(PLAYER);
        raffle.enterRaffle{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1); //We add interval and +1 to make sure we are past the interval
        vm.roll(block.number + 1); //This is to make sure we are in the next block

        //Act/Assert 
        raffle.performUpkeep(""); //This should not revert since checkUpkeep should return true
    }

    function testPerformUpkeepUpdatesRaffleStateAndEmitsRequestId() public {
    // Arrange
    vm.prank(PLAYER);
    raffle.enterRaffle{value: entranceFee}();
    vm.warp(block.timestamp + interval + 1);
    vm.roll(block.number + 1);

    // Act
    vm.recordLogs();
    raffle.performUpkeep("");
    Vm.Log[] memory entries = vm.getRecordedLogs();

    // Safely get the Raffle event (the last event logged in performUpkeep)
    Vm.Log memory raffleEvent = entries[entries.length - 1];

    bytes32 requestId;
    if (raffleEvent.topics.length > 1) {
        // If event parameter is indexed: event RequestedRaffleWinner(uint256 indexed requestId);
        requestId = raffleEvent.topics[1];
    } else {
        // If event parameter is NOT indexed: event RequestedRaffleWinner(uint256 requestId);
        requestId = bytes32(raffleEvent.data);
    }

    Raffle.RaffleState raffleState = raffle.getRaffleState();

    // Assert
    assert(uint256(requestId) > 0);
    assert(uint256(raffleState) == 1); // 0 = OPEN, 1 = CALCULATING
}

/*//////////////////////////////////////////////////////////////
                        FULFILLRANDOMWORDS
//////////////////////////////////////////////////////////////*/
    modifier skipFork() {
        if (block.chainid != 31337) {
            return;
        }
        _;
    }


    function testFulfillRandomWordsCanOnlyBeCalledAfterPerformUpkeep(
    uint256 randomRequestId
) public raffleEntered skipFork{
    // Arrange / Act / Assert
    vm.expectRevert(VRFCoordinatorV2_5Mock.InvalidRequest.selector);
    VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(
        randomRequestId,
        address(raffle)
    );
}

    function testFulfillRandomWordsPicksAWinnerResetsAndSendsMoneyToWinner() public raffleEntered skipFork {
        //Arrange 
        uint256 additionalEntrants = 3; // 4 total
        uint160 startingIndex = 1; //We start at 1 since we already have 1 player in the raffle from the modifier
        address expectedWinner = address(1);

        for(uint160 i = startingIndex; i < startingIndex + additionalEntrants; i++) {
            address newPlayer = address(i); //Change any number to uint160 to get a valid address
            hoax(newPlayer, 1 ether); //Give the new player 1 ether
            raffle.enterRaffle{value: entranceFee}(); //Enter the raffle
        }
        uint256 startingTimeStamp = raffle.getLastTimeStamp();
        uint256 winnerStartingBalance = expectedWinner.balance;

        //Act 
        vm.recordLogs(); //Record all the logs emitted during performUpkeep
        raffle.performUpkeep(""); //This will emit the RequestedRaffleWinner event
        Vm.Log[] memory entries = vm.getRecordedLogs(); //Get all the logs emitted during performUpkeep
        bytes32 requestId = entries[1].topics[1]; //Get the requestId from the RequestedRaffleWinner event
        VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(uint256(requestId), address(raffle)); //This will emit the WinnerPicked event

        //Assert 
        address recentWinner = raffle.getRecentWinner();
        Raffle.RaffleState raffleState = raffle.getRaffleState();
        uint256 winnerBalance = recentWinner.balance;
        uint256 endingTimeStamp = raffle.getLastTimeStamp();
        uint256 prize = entranceFee * (additionalEntrants + 1); //Total prize is entranceFee * number of players

        assert(recentWinner == expectedWinner);
        assert(uint256(raffleState) == 0); // 0 = OPEN, 1 = CALCULATING
        assert(winnerBalance == winnerStartingBalance + prize);
        assert(endingTimeStamp > startingTimeStamp);
    }
}