// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

// 1. Updated imports to use V2 (NOT V2Plus) matching your 1.1.1 version
import {VRFConsumerBaseV2Plus} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";
/**
 * @title A sample raffle contract
 * @author Bhushan Pradeep
 * @notice This contract is for creating a very simple raffle
 */
contract Raffle is VRFConsumerBaseV2Plus {
    /*Errors*/
    error Raffle__SendMoreEthToEnterRaffle();
    error Raffle__TransferFailed();
    error Raffle__RaffleNotOpen();
    error Raffle__UpkeepNotNeeded(uint256 balance, uint256 length, uint256 state);

    /*Type Declarations*/
    enum RaffleState {
        OPEN,
        CALCULATING
    }


    /*State Variables*/
    uint16 private constant REQUEST_CONFIRMATIONS = 3;
    uint32 private constant NUM_WORDS = 1;
    uint256 private immutable i_entranceFee;
    //@dev The duration of the lottery in seconds
    uint256 private immutable i_interval;
    address payable[] private s_players;
    uint256 private s_lastTimeStamp;
    address private s_recentWinner;
    RaffleState private s_raffleState;


    // Temporary VRF placeholder declarations so the compiler knows these exist
    bytes32 private immutable i_keyHash;
    uint256 private immutable i_subscriptionId; 
    uint32 private immutable i_callbackGasLimit;
    
    /*Events*/
    event EntryInRaffle(address indexed player);
    event WinnerPicked(address indexed winner);
    event RequestedRaffleWinner(uint256 indexed requestId);

    // Pass the coordinator address up to the parent contract's constructor
    constructor(
        uint256 entranceFee,
        uint256 interval,
        address vrfCoordinator,
        bytes32 gasLane,
        uint256 subscriptionId,
        uint32 callbackGasLimit
    ) VRFConsumerBaseV2Plus(vrfCoordinator) {
        i_entranceFee = entranceFee;
        i_interval = interval;
        s_lastTimeStamp = block.timestamp;
        i_keyHash = gasLane;
        i_subscriptionId = subscriptionId;
        i_callbackGasLimit = callbackGasLimit;
        s_raffleState = RaffleState(0);
    }

    function enterRaffle() external payable {
        // require(msg.value >= i_entranceFee, "Not enough ETH sent!");
        if (msg.value < i_entranceFee) {
            revert Raffle__SendMoreEthToEnterRaffle();
        }

        if(s_raffleState != RaffleState(0)) {
            revert Raffle__RaffleNotOpen();
        }
        s_players.push(payable(msg.sender));
        emit EntryInRaffle(msg.sender);
    }

    //When should the winner be picked?
    /**
     * @dev This is the function that the Chainlink nodes call to see if they can perform upkeep (if the lottery is ready to be picked)
     * The following should be true in order to return true:
     * 1. The time interval has passed between raffle runs
     * 2. The lottery is open
     * 3. The contract has ETH
     * 4. The subscription is funded with LINK
     * @param - ignored
     * @return upkeepNeeded - true if it's time to restart the lottery
     * @return - ignored
     */
    function checkUpkeep(bytes memory /* checkData */) 
        public 
        view
        returns (bool upkeepNeeded, bytes memory /* performData */)
        {
            bool timeHasPassed = ((block.timestamp - s_lastTimeStamp) >= i_interval);
            bool isOpen = (s_raffleState == RaffleState.OPEN);
            bool hasBalance = address(this).balance > 0;
            bool hasPlayers = s_players.length > 0;
            upkeepNeeded = (timeHasPassed && isOpen && hasBalance && hasPlayers);
            return (upkeepNeeded, "0x0");
        }

    

    // 1. Get a random winner
    // 2. Use the random number to pick a winner
    // 3. Automatically call the pickWinner function after a certain time interval
    function performUpkeep (bytes memory /* performData */) external {
        // Check to see if enough time has passed
        (bool upkeepNeeded, ) = checkUpkeep(hex""); 
        if (!upkeepNeeded) {
            revert Raffle__UpkeepNotNeeded(address(this).balance, s_players.length, uint256(s_raffleState));
        }

        s_raffleState = RaffleState(1);

        
        // To get a random number
        // 1. Request a random number from Chainlink VRF
        // 2. Get the random number from Chainlink VRF

        // V2 uses the direct interface function call, not the V2Plus struct!
        VRFV2PlusClient.RandomWordsRequest memory request = VRFV2PlusClient.RandomWordsRequest({
    keyHash: i_keyHash,
    subId: i_subscriptionId,
    requestConfirmations: REQUEST_CONFIRMATIONS,
    callbackGasLimit: i_callbackGasLimit,
    numWords: NUM_WORDS,
    extraArgs: VRFV2PlusClient._argsToBytes(
        VRFV2PlusClient.ExtraArgsV1({nativePayment: false})
    )
});

uint256 requestId = s_vrfCoordinator.requestRandomWords(request);
        emit RequestedRaffleWinner(requestId);
    }

    // Inheriting from VRFConsumerBaseV2 requires this function to compile successfully
    // CEI: Checks, Effects, Interactions pattern
    function fulfillRandomWords(
    uint256 /*requestId*/,
    uint256[] calldata randomWords 
)
        internal
        override
    {
        //Checks
        // s_player = 10 
        // rng = 154984321
        // 154984321 % 10 = 1

        //Effect (Internal Contract State)
        uint256 indexOfWinner = randomWords[0] %s_players.length;
        address payable recentWinner = s_players[indexOfWinner];
        s_recentWinner = recentWinner;


        s_raffleState = RaffleState.OPEN;
        s_players = new address payable[](0);
        s_lastTimeStamp = block.timestamp; //Restart the timer for the next raffle
        emit WinnerPicked(recentWinner);
        
        //Interactions (External Contract Interactions)
        (bool success,) = recentWinner.call{value: address(this).balance}("");
        if(!success) {
            revert Raffle__TransferFailed();
        }
        
    }

    /**
     * Getter Functions
     */

    function getEntranceFee() external view returns (uint256) {
        return i_entranceFee;
    }

    function getRaffleState() external view returns(RaffleState) {
        return s_raffleState;
    }

    function getPlayer(uint256 indexOfPlayer) external view returns(address) {
        return s_players[indexOfPlayer];
    }

    function getLastTimeStamp() external view returns(uint256) {
        return s_lastTimeStamp;
    }

    function getRecentWinner() external view returns (address) {
        return s_recentWinner;
    }
}
