// SPDX-License-Identifier: MIT
pragma solidity 0.8.7;

import "./token/IAgoraToken.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

/// @title Central contract of agora.space, tracking community member limits and distributing rewards
contract AgoraBank is Ownable, ReentrancyGuard {
    address public immutable agoAddress;
    uint256 public rewardPerBlock = 100_000_000_000_000_000; // 0.1 AGO by default
    uint256 public lockInterval = 586_868; // ≈ 90 days with ~13.25s block time
    uint256 public totalStakes;

    struct StakeItem {
        uint256 amount;
        uint128 lockExpires;
        uint128 countRewardsFrom;
    }

    // communityId -> user -> stake
    mapping(uint256 => mapping(address => StakeItem)) public stakes;

    event Deposit(uint256 indexed communityId, address indexed wallet, uint256 amount);
    event Withdraw(uint256 indexed communityId, address indexed wallet, uint256 amount);
    event RewardClaimed(uint256[] communityIds, address indexed wallet);
    event RewardChanged(uint256 newRewardPerBlock);

    error StakeNotExpired();

    /// @notice Sets the address of the token used for staking and rewards
    constructor(address _agoAddress) {
        agoAddress = _agoAddress;
    }

    /// @notice Stake AGO tokens into a community; claims rewards automatically
    /// @param _communityId Community ID to stake into
    /// @param _amount Amount to stake
    function deposit(uint256 _communityId, uint256 _amount) external nonReentrant {
        require(_amount > 0, "Amount=0");

        // Claim rewards for this community before state changes
        uint256;
        communityArray[0] = _communityId;
        claimReward(communityArray);

        // Pull tokens first (checks-effects-interactions)
        IAgoraToken(agoAddress).transferFrom(msg.sender, address(this), _amount);

        // Update stake details
        StakeItem storage s = stakes[_communityId][msg.sender];
        s.amount += _amount;
        s.lockExpires = uint128(block.number + lockInterval);

        totalStakes += _amount;

        emit Deposit(_communityId, msg.sender, _amount);
    }

    /// @notice Withdraw staked tokens after the timelock expires; claims rewards automatically
    /// @param _communityId Community ID where the stake exists
    /// @param _amount Amount to withdraw
    function withdraw(uint256 _communityId, uint256 _amount) external nonReentrant {
        require(_amount > 0, "Amount=0");

        StakeItem storage stakeData = stakes[_communityId][msg.sender];

        // Timelock check
        if (stakeData.lockExpires >= block.number) revert StakeNotExpired();

        // Claim rewards for this community before changing stake
        uint256;
        communityArray[0] = _communityId;
        claimReward(communityArray);

        // Adjust stake (will revert on underflow if withdrawing more than staked)
        stakeData.amount -= _amount;
        totalStakes -= _amount;

        // Transfer tokens out
        IAgoraToken(agoAddress).transfer(msg.sender, _amount);

        emit Withdraw(_communityId, msg.sender, _amount);
    }

    /// @notice Mint rewards for the sender based on stakes across communities
    /// @dev Rewards from the current block are counted starting from the *next* call
    /// @param _communityIds Array of community IDs where rewards should be claimed
    function claimReward(uint256[] memory _communityIds) public nonReentrant {
        uint256 weightedBlocks; // sum over communities: (elapsedBlocks_i * stake_i)

        for (uint256 i = 0; i < _communityIds.length; i++) {
            StakeItem storage s = stakes[_communityIds[i]][msg.sender];
            uint256 staked = s.amount;

            // Only accrue if user has stake in this community
            if (staked > 0) {
                uint256 last = uint256(s.countRewardsFrom);
                uint256 elapsed = (last == 0) ? 0 : (block.number - last);
                // On the very first claim for a stake, last may be 0; we treat it as no elapsed accrual
                weightedBlocks += (elapsed * staked);
            }

            // Start counting from the current block going forward
            s.countRewardsFrom = uint128(block.number);
        }

        if (weightedBlocks > 0 && totalStakes > 0) {
            uint256 reward = (weightedBlocks * rewardPerBlock) / totalStakes;
            if (reward > 0) {
                IAgoraToken(agoAddress).mint(msg.sender, reward);
            }
        }

        emit RewardClaimed(_communityIds, msg.sender);
    }

    /// @notice Change the AGO amount minted per block as a reward
    /// @param _rewardAmount Amount of AGO in wei
    function changeRewardPerBlock(uint256 _rewardAmount) external onlyOwner {
        rewardPerBlock = _rewardAmount;
        emit RewardChanged(_rewardAmount);
    }

    /// @notice Change the lock duration in blocks
    /// @param _blocks Number of blocks to lock newly deposited stakes
    function changeTimelockInterval(uint256 _blocks) external onlyOwner {
        lockInterval = _blocks;
    }

    /// @notice View-only reward calculation for the sender across communities
    /// @dev Mirrors the weighted logic used in {claimReward}
    /// @param _communityIds Array of community IDs to include in the calculation
    function getReward(uint256[] calldata _communityIds) external view returns (uint256) {
        uint256 weightedBlocks; // sum over communities: (elapsedBlocks_i * stake_i)

        for (uint256 i = 0; i < _communityIds.length; i++) {
            StakeItem storage s = stakes[_communityIds[i]][msg.sender];
            uint256 staked = s.amount;

            if (staked > 0) {
                uint256 last = uint256(s.countRewardsFrom);
                if (last != 0 && block.number > last) {
                    uint256 elapsed = block.number - last;
                    weightedBlocks += (elapsed * staked);
                }
            }
        }

        if (weightedBlocks == 0 || totalStakes == 0) return 0;
        return (weightedBlocks * rewardPerBlock) / totalStakes;
    }
}
