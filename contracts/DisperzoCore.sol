// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/token/ERC1155/IERC1155.sol";
import "@openzeppelin/contracts/token/ERC1155/IERC1155Receiver.sol";
import "@openzeppelin/contracts/utils/introspection/ERC165.sol";
import "./IDisperzoCore.sol";

/**
 * @title DisperzoCore
 * @dev Main contract for Disperzo bulk token distribution platform
 * Supports ERC20, ERC721, and ERC1155 token standards
 */
contract DisperzoCore is IDisperzoCore, Ownable, ReentrancyGuard, Pausable, IERC1155Receiver, ERC165 {
    using SafeERC20 for IERC20;

    // ============ STATE VARIABLES ============
    
    uint256 private _distributionCounter;
    uint256 private _platformFee; // in basis points (1/10000)
    address private _feeRecipient;
    
    mapping(uint256 => Distribution) private _distributions;
    mapping(address => uint256[]) private _creatorDistributions;
    mapping(address => mapping(address => uint256)) private _collectedFees; // token => recipient => amount
    
    // ============ CONSTANTS ============
    
    uint256 private constant MAX_FEE = 500; // 5% max fee
    uint256 private constant MAX_BATCH_SIZE = 1000; // Max recipients per batch
    
    // ============ MODIFIERS ============
    
    modifier validFeePercentage(uint256 feePercentage) {
        require(feePercentage <= MAX_FEE, "Fee too high");
        _;
    }
    
    modifier validBatchSize(uint256 size) {
        require(size > 0 && size <= MAX_BATCH_SIZE, "Invalid batch size");
        _;
    }
    
    modifier validDistribution(uint256 distributionId) {
        require(_distributions[distributionId].creator != address(0), "Distribution not found");
        _;
    }
    
    // ============ CONSTRUCTOR ============
    
    constructor(address initialOwner, uint256 initialFee, address initialFeeRecipient) 
        Ownable(initialOwner)
        validFeePercentage(initialFee)
    {
        _platformFee = initialFee;
        _feeRecipient = initialFeeRecipient;
        _distributionCounter = 1;
    }
    
    // ============ CORE FUNCTIONS ============
    
    /**
     * @dev Bulk transfer ERC20 tokens to multiple recipients
     */
    function bulkTransferERC20(
        ERC20Transfer[] calldata transfers,
        string calldata name,
        string calldata description
    ) external payable override nonReentrant whenNotPaused returns (uint256 distributionId) {
        require(transfers.length > 0, "No transfers provided");
        
        (uint256 totalRecipients, uint256 totalValue) = _validateAndCalculateERC20Totals(transfers);
        
        // Create distribution record
        distributionId = _createDistribution(name, description, totalRecipients, totalValue);
        
        // Execute transfers
        for (uint256 i = 0; i < transfers.length; i++) {
            _executeERC20Transfers(distributionId, transfers[i]);
        }
        
        // Mark distribution as completed
        _completeDistribution(distributionId);
    }
    
    /**
     * @dev Bulk transfer ERC721 tokens to multiple recipients
     */
    function bulkTransferERC721(
        ERC721Transfer[] calldata transfers,
        string calldata name,
        string calldata description
    ) external override nonReentrant whenNotPaused returns (uint256 distributionId) {
        require(transfers.length > 0, "No transfers provided");
        
        uint256 totalRecipients = _validateAndCalculateERC721Totals(transfers);
        
        // Create distribution record
        distributionId = _createDistribution(name, description, totalRecipients, 0);
        
        // Execute transfers
        for (uint256 i = 0; i < transfers.length; i++) {
            _executeERC721Transfers(distributionId, transfers[i]);
        }
        
        // Mark distribution as completed
        _completeDistribution(distributionId);
    }
    
    /**
     * @dev Bulk transfer ERC1155 tokens to multiple recipients
     */
    function bulkTransferERC1155(
        ERC1155Transfer[] calldata transfers,
        string calldata name,
        string calldata description
    ) external override nonReentrant whenNotPaused returns (uint256 distributionId) {
        require(transfers.length > 0, "No transfers provided");
        
        (uint256 totalRecipients, uint256 totalValue) = _validateAndCalculateERC1155Totals(transfers);
        
        // Create distribution record
        distributionId = _createDistribution(name, description, totalRecipients, totalValue);
        
        // Execute transfers
        for (uint256 i = 0; i < transfers.length; i++) {
            _executeERC1155Transfers(distributionId, transfers[i]);
        }
        
        // Mark distribution as completed
        _completeDistribution(distributionId);
    }
    
    /**
     * @dev Mixed bulk transfer supporting multiple token standards
     */
    function mixedBulkTransfer(
        ERC20Transfer[] calldata erc20Transfers,
        ERC721Transfer[] calldata erc721Transfers,
        ERC1155Transfer[] calldata erc1155Transfers,
        string calldata name,
        string calldata description
    ) external payable override nonReentrant whenNotPaused returns (uint256 distributionId) {
        (uint256 totalRecipients, uint256 totalValue) = _validateAndCalculateMixedTotals(erc20Transfers, erc721Transfers, erc1155Transfers);
        
        require(totalRecipients > 0, "No transfers provided");
        
        // Create distribution record
        distributionId = _createDistribution(name, description, totalRecipients, totalValue);
        
        // Execute ERC20 transfers
        for (uint256 i = 0; i < erc20Transfers.length; i++) {
            _executeERC20Transfers(distributionId, erc20Transfers[i]);
        }
        
        // Execute ERC721 transfers
        for (uint256 i = 0; i < erc721Transfers.length; i++) {
            _executeERC721Transfers(distributionId, erc721Transfers[i]);
        }
        
        // Execute ERC1155 transfers
        for (uint256 i = 0; i < erc1155Transfers.length; i++) {
            _executeERC1155Transfers(distributionId, erc1155Transfers[i]);
        }
        
        // Mark distribution as completed
        _completeDistribution(distributionId);
    }
    
    // ============ INTERNAL FUNCTIONS ============
    
    function _validateAndCalculateERC20Totals(ERC20Transfer[] calldata transfers) internal returns (uint256 totalRecipients, uint256 totalValue) {
        for (uint256 i = 0; i < transfers.length; i++) {
            ERC20Transfer calldata transfer = transfers[i];
            require(transfer.recipients.length > 0, "Empty recipients array");
            require(transfer.recipients.length == transfer.amounts.length, "Array length mismatch");
            require(transfer.recipients.length <= MAX_BATCH_SIZE, "Batch too large");
            
            totalRecipients += transfer.recipients.length;
            
            // Calculate total amount for this token
            uint256 tokenTotal = 0;
            for (uint256 j = 0; j < transfer.amounts.length; j++) {
                require(transfer.amounts[j] > 0, "Zero amount");
                tokenTotal += transfer.amounts[j];
            }
            totalValue += tokenTotal;
            
            // Transfer tokens from sender to contract
            IERC20(transfer.token).safeTransferFrom(msg.sender, address(this), tokenTotal);
        }
    }
    
    function _validateAndCalculateERC721Totals(ERC721Transfer[] calldata transfers) internal returns (uint256 totalRecipients) {
        for (uint256 i = 0; i < transfers.length; i++) {
            ERC721Transfer calldata transfer = transfers[i];
            require(transfer.recipients.length > 0, "Empty recipients array");
            require(transfer.recipients.length == transfer.tokenIds.length, "Array length mismatch");
            require(transfer.recipients.length <= MAX_BATCH_SIZE, "Batch too large");
            
            totalRecipients += transfer.recipients.length;
            
            // Transfer tokens from sender to contract
            for (uint256 j = 0; j < transfer.tokenIds.length; j++) {
                IERC721(transfer.token).transferFrom(msg.sender, address(this), transfer.tokenIds[j]);
            }
        }
    }
    
    function _validateAndCalculateERC1155Totals(ERC1155Transfer[] calldata transfers) internal returns (uint256 totalRecipients, uint256 totalValue) {
        for (uint256 i = 0; i < transfers.length; i++) {
            ERC1155Transfer calldata transfer = transfers[i];
            require(transfer.recipients.length > 0, "Empty recipients array");
            require(transfer.recipients.length == transfer.tokenIds.length, "Array length mismatch");
            require(transfer.recipients.length == transfer.amounts.length, "Array length mismatch");
            require(transfer.recipients.length <= MAX_BATCH_SIZE, "Batch too large");
            
            totalRecipients += transfer.recipients.length;
            
            // Calculate total amount for this token
            uint256 tokenTotal = 0;
            for (uint256 j = 0; j < transfer.amounts.length; j++) {
                require(transfer.amounts[j] > 0, "Zero amount");
                tokenTotal += transfer.amounts[j];
            }
            totalValue += tokenTotal;
            
            // Transfer tokens from sender to contract
            IERC1155(transfer.token).safeBatchTransferFrom(
                msg.sender,
                address(this),
                transfer.tokenIds,
                transfer.amounts,
                ""
            );
        }
    }
    
    function _validateAndCalculateMixedTotals(
        ERC20Transfer[] calldata erc20Transfers,
        ERC721Transfer[] calldata erc721Transfers,
        ERC1155Transfer[] calldata erc1155Transfers
    ) internal returns (uint256 totalRecipients, uint256 totalValue) {
        // Calculate ERC20 totals
        for (uint256 i = 0; i < erc20Transfers.length; i++) {
            ERC20Transfer calldata transfer = erc20Transfers[i];
            require(transfer.recipients.length > 0, "Empty recipients array");
            require(transfer.recipients.length == transfer.amounts.length, "Array length mismatch");
            require(transfer.recipients.length <= MAX_BATCH_SIZE, "Batch too large");
            
            totalRecipients += transfer.recipients.length;
            
            uint256 tokenTotal = 0;
            for (uint256 j = 0; j < transfer.amounts.length; j++) {
                require(transfer.amounts[j] > 0, "Zero amount");
                tokenTotal += transfer.amounts[j];
            }
            totalValue += tokenTotal;
            
            IERC20(transfer.token).safeTransferFrom(msg.sender, address(this), tokenTotal);
        }
        
        // Calculate ERC721 totals
        for (uint256 i = 0; i < erc721Transfers.length; i++) {
            ERC721Transfer calldata transfer = erc721Transfers[i];
            require(transfer.recipients.length > 0, "Empty recipients array");
            require(transfer.recipients.length == transfer.tokenIds.length, "Array length mismatch");
            require(transfer.recipients.length <= MAX_BATCH_SIZE, "Batch too large");
            
            totalRecipients += transfer.recipients.length;
            
            for (uint256 j = 0; j < transfer.tokenIds.length; j++) {
                IERC721(transfer.token).transferFrom(msg.sender, address(this), transfer.tokenIds[j]);
            }
        }
        
        // Calculate ERC1155 totals
        for (uint256 i = 0; i < erc1155Transfers.length; i++) {
            ERC1155Transfer calldata transfer = erc1155Transfers[i];
            require(transfer.recipients.length > 0, "Empty recipients array");
            require(transfer.recipients.length == transfer.tokenIds.length, "Array length mismatch");
            require(transfer.recipients.length == transfer.amounts.length, "Array length mismatch");
            require(transfer.recipients.length <= MAX_BATCH_SIZE, "Batch too large");
            
            totalRecipients += transfer.recipients.length;
            
            uint256 tokenTotal = 0;
            for (uint256 j = 0; j < transfer.amounts.length; j++) {
                require(transfer.amounts[j] > 0, "Zero amount");
                tokenTotal += transfer.amounts[j];
            }
            totalValue += tokenTotal;
            
            IERC1155(transfer.token).safeBatchTransferFrom(
                msg.sender,
                address(this),
                transfer.tokenIds,
                transfer.amounts,
                ""
            );
        }
    }
    
    function _createDistribution(
        string calldata name,
        string calldata description,
        uint256 totalRecipients,
        uint256 totalValue
    ) internal returns (uint256 distributionId) {
        distributionId = _distributionCounter++;
        
        _distributions[distributionId] = Distribution({
            id: distributionId,
            creator: msg.sender,
            name: name,
            description: description,
            createdAt: block.timestamp,
            totalRecipients: totalRecipients,
            totalValue: totalValue,
            isActive: true,
            isCompleted: false,
            completedAt: 0
        });
        
        _creatorDistributions[msg.sender].push(distributionId);
        
        emit DistributionCreated(distributionId, msg.sender, name, totalRecipients, totalValue);
    }
    
    function _executeERC20Transfers(uint256 distributionId, ERC20Transfer calldata transfer) internal {
        uint256 totalAmount = 0;
        for (uint256 i = 0; i < transfer.amounts.length; i++) {
            totalAmount += transfer.amounts[i];
        }
        
        // Calculate fee
        uint256 feeAmount = (totalAmount * _platformFee) / 10000;
        
        if (feeAmount > 0) {
            _collectedFees[transfer.token][_feeRecipient] += feeAmount;
            emit FeeCollected(transfer.token, _feeRecipient, feeAmount);
        }
        
        // Transfer tokens to recipients (full amounts)
        for (uint256 i = 0; i < transfer.recipients.length; i++) {
            IERC20(transfer.token).safeTransfer(transfer.recipients[i], transfer.amounts[i]);
        }
        
        emit ERC20BulkTransfer(
            distributionId,
            transfer.token,
            transfer.recipients,
            transfer.amounts,
            totalAmount
        );
    }
    
    function _executeERC721Transfers(uint256 distributionId, ERC721Transfer calldata transfer) internal {
        for (uint256 i = 0; i < transfer.recipients.length; i++) {
            IERC721(transfer.token).transferFrom(address(this), transfer.recipients[i], transfer.tokenIds[i]);
        }
        
        emit ERC721BulkTransfer(
            distributionId,
            transfer.token,
            transfer.recipients,
            transfer.tokenIds
        );
    }
    
    function _executeERC1155Transfers(uint256 distributionId, ERC1155Transfer calldata transfer) internal {
        for (uint256 i = 0; i < transfer.recipients.length; i++) {
            IERC1155(transfer.token).safeTransferFrom(
                address(this),
                transfer.recipients[i],
                transfer.tokenIds[i],
                transfer.amounts[i],
                ""
            );
        }
        
        emit ERC1155BulkTransfer(
            distributionId,
            transfer.token,
            transfer.recipients,
            transfer.tokenIds,
            transfer.amounts
        );
    }
    
    function _completeDistribution(uint256 distributionId) internal {
        Distribution storage distribution = _distributions[distributionId];
        distribution.isCompleted = true;
        distribution.completedAt = block.timestamp;
        
        emit DistributionCompleted(
            distributionId,
            distribution.creator,
            distribution.totalRecipients,
            distribution.totalValue
        );
    }
    
    // ============ VIEW FUNCTIONS ============
    
    function getDistribution(uint256 distributionId) external view override returns (Distribution memory) {
        return _distributions[distributionId];
    }
    
    function getDistributionsByCreator(address creator) external view override returns (uint256[] memory) {
        return _creatorDistributions[creator];
    }
    
    function getTotalDistributions() external view override returns (uint256) {
        return _distributionCounter - 1;
    }
    
    function getPlatformFee() external view override returns (uint256) {
        return _platformFee;
    }
    
    function getFeeRecipient() external view override returns (address) {
        return _feeRecipient;
    }
    
    function getCollectedFees(address token, address recipient) external view returns (uint256) {
        return _collectedFees[token][recipient];
    }
    
    // ============ ADMIN FUNCTIONS ============
    
    function setPlatformFee(uint256 feePercentage) external override onlyOwner validFeePercentage(feePercentage) {
        _platformFee = feePercentage;
    }
    
    function setFeeRecipient(address recipient) external override onlyOwner {
        require(recipient != address(0), "Invalid recipient");
        _feeRecipient = recipient;
    }
    
    function withdrawFees(address token, uint256 amount) external override onlyOwner {
        require(amount > 0, "Amount must be greater than 0");
        require(_collectedFees[token][_feeRecipient] >= amount, "Insufficient fees");
        
        _collectedFees[token][_feeRecipient] -= amount;
        
        if (token == address(0)) {
            (bool success, ) = _feeRecipient.call{value: amount}("");
            require(success, "ETH transfer failed");
        } else {
            IERC20(token).safeTransfer(_feeRecipient, amount);
        }
    }
    
    function pause() external onlyOwner {
        _pause();
    }
    
    function unpause() external onlyOwner {
        _unpause();
    }
    
    // ============ EMERGENCY FUNCTIONS ============
    
    /**
     * @dev Emergency function to recover stuck tokens (owner only)
     */
    function emergencyWithdraw(address token, address to, uint256 amount) external onlyOwner {
        require(to != address(0), "Invalid recipient");
        require(amount > 0, "Amount must be greater than 0");
        
        if (token == address(0)) {
            (bool success, ) = to.call{value: amount}("");
            require(success, "ETH transfer failed");
        } else {
            IERC20(token).safeTransfer(to, amount);
        }
    }
    
    // ============ ERC165 FUNCTIONS ============
    
    function supportsInterface(bytes4 interfaceId) public view virtual override(ERC165, IERC165) returns (bool) {
        return
            interfaceId == type(IERC1155Receiver).interfaceId ||
            super.supportsInterface(interfaceId);
    }
    
    // ============ ERC1155 RECEIVER FUNCTIONS ============
    
    function onERC1155Received(
        address operator,
        address from,
        uint256 id,
        uint256 value,
        bytes calldata data
    ) external override returns (bytes4) {
        return this.onERC1155Received.selector;
    }
    
    function onERC1155BatchReceived(
        address operator,
        address from,
        uint256[] calldata ids,
        uint256[] calldata values,
        bytes calldata data
    ) external override returns (bytes4) {
        return this.onERC1155BatchReceived.selector;
    }
    
    // ============ RECEIVE FUNCTION ============
    
    receive() external payable {
        // Allow contract to receive ETH
    }
}
