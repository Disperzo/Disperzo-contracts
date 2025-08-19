// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title IDisperzoCore
 * @dev Interface for the Disperzo core contract that handles bulk token distributions
 */
interface IDisperzoCore {
    // ============ STRUCTS ============
    
    struct ERC20Transfer {
        address token;
        address[] recipients;
        uint256[] amounts;
    }
    
    struct ERC721Transfer {
        address token;
        address[] recipients;
        uint256[] tokenIds;
    }
    
    struct ERC1155Transfer {
        address token;
        address[] recipients;
        uint256[] tokenIds;
        uint256[] amounts;
    }
    
    struct Distribution {
        uint256 id;
        address creator;
        string name;
        string description;
        uint256 createdAt;
        uint256 totalRecipients;
        uint256 totalValue;
        bool isActive;
        bool isCompleted;
        uint256 completedAt;
    }
    
    struct Recipient {
        address wallet;
        uint256 amount;
        bool hasReceived;
        uint256 receivedAt;
    }
    
    // ============ EVENTS ============
    
    event DistributionCreated(
        uint256 indexed distributionId,
        address indexed creator,
        string name,
        uint256 totalRecipients,
        uint256 totalValue
    );
    
    event ERC20BulkTransfer(
        uint256 indexed distributionId,
        address indexed token,
        address[] recipients,
        uint256[] amounts,
        uint256 totalAmount
    );
    
    event ERC721BulkTransfer(
        uint256 indexed distributionId,
        address indexed token,
        address[] recipients,
        uint256[] tokenIds
    );
    
    event ERC1155BulkTransfer(
        uint256 indexed distributionId,
        address indexed token,
        address[] recipients,
        uint256[] tokenIds,
        uint256[] amounts
    );
    
    event DistributionCompleted(
        uint256 indexed distributionId,
        address indexed creator,
        uint256 totalRecipients,
        uint256 totalValue
    );
    
    event FeeCollected(
        address indexed token,
        address indexed recipient,
        uint256 amount
    );
    
    // ============ CORE FUNCTIONS ============
    
    /**
     * @dev Bulk transfer ERC20 tokens to multiple recipients
     * @param transfers Array of ERC20 transfer data
     * @param name Name of the distribution
     * @param description Description of the distribution
     */
    function bulkTransferERC20(
        ERC20Transfer[] calldata transfers,
        string calldata name,
        string calldata description
    ) external payable returns (uint256 distributionId);
    
    /**
     * @dev Bulk transfer ERC721 tokens to multiple recipients
     * @param transfers Array of ERC721 transfer data
     * @param name Name of the distribution
     * @param description Description of the distribution
     */
    function bulkTransferERC721(
        ERC721Transfer[] calldata transfers,
        string calldata name,
        string calldata description
    ) external returns (uint256 distributionId);
    
    /**
     * @dev Bulk transfer ERC1155 tokens to multiple recipients
     * @param transfers Array of ERC1155 transfer data
     * @param name Name of the distribution
     * @param description Description of the distribution
     */
    function bulkTransferERC1155(
        ERC1155Transfer[] calldata transfers,
        string calldata name,
        string calldata description
    ) external returns (uint256 distributionId);
    
    /**
     * @dev Mixed bulk transfer supporting multiple token standards
     * @param erc20Transfers Array of ERC20 transfer data
     * @param erc721Transfers Array of ERC721 transfer data
     * @param erc1155Transfers Array of ERC1155 transfer data
     * @param name Name of the distribution
     * @param description Description of the distribution
     */
    function mixedBulkTransfer(
        ERC20Transfer[] calldata erc20Transfers,
        ERC721Transfer[] calldata erc721Transfers,
        ERC1155Transfer[] calldata erc1155Transfers,
        string calldata name,
        string calldata description
    ) external payable returns (uint256 distributionId);
    
    // ============ VIEW FUNCTIONS ============
    
    /**
     * @dev Get distribution details by ID
     * @param distributionId The distribution ID
     * @return Distribution details
     */
    function getDistribution(uint256 distributionId) external view returns (Distribution memory);
    
    /**
     * @dev Get all distributions created by an address
     * @param creator The creator address
     * @return Array of distribution IDs
     */
    function getDistributionsByCreator(address creator) external view returns (uint256[] memory);
    
    /**
     * @dev Get total distributions count
     * @return Total number of distributions
     */
    function getTotalDistributions() external view returns (uint256);
    
    /**
     * @dev Get platform fee percentage
     * @return Fee percentage in basis points (1/10000)
     */
    function getPlatformFee() external view returns (uint256);
    
    /**
     * @dev Get platform fee recipient
     * @return Fee recipient address
     */
    function getFeeRecipient() external view returns (address);
    
    // ============ ADMIN FUNCTIONS ============
    
    /**
     * @dev Set platform fee percentage (admin only)
     * @param feePercentage Fee percentage in basis points
     */
    function setPlatformFee(uint256 feePercentage) external;
    
    /**
     * @dev Set platform fee recipient (admin only)
     * @param recipient New fee recipient address
     */
    function setFeeRecipient(address recipient) external;
    
    /**
     * @dev Withdraw collected fees (admin only)
     * @param token Token address to withdraw (address(0) for ETH)
     * @param amount Amount to withdraw
     */
    function withdrawFees(address token, uint256 amount) external;
}
