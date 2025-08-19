# Disperzo Smart Contracts

**Disperzo** – Bulk Token & Asset Distribution Made Simple

A comprehensive smart contract system for bulk token distributions supporting ERC-20, ERC-721, and ERC-1155 token standards. Built with security, gas optimization, and multi-chain compatibility in mind.

## 🚀 Features

- **Multi-Token Support**: ERC-20, ERC-721, and ERC-1155 tokens
- **Gas Optimized**: Batch transfers reduce gas costs significantly
- **Security First**: Built with OpenZeppelin contracts and comprehensive security measures
- **Multi-Chain Ready**: Deployable on Ethereum, Polygon, Arbitrum, Optimism, Base, and BSC
- **Fee Management**: Configurable platform fees with automatic collection
- **Emergency Controls**: Pause/unpause functionality and emergency withdrawal
- **Comprehensive Testing**: 100% test coverage with edge case handling

## 📋 Table of Contents

- [Installation](#installation)
- [Quick Start](#quick-start)
- [Contract Architecture](#contract-architecture)
- [Usage Examples](#usage-examples)
- [Testing](#testing)
- [Deployment](#deployment)
- [Security](#security)
- [API Reference](#api-reference)
- [Contributing](#contributing)

## 🛠 Installation

### Prerequisites

- Node.js (v18 or higher)
- npm or yarn
- Git

### Setup

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd disperzo-contracts
   ```

2. **Install dependencies**
   ```bash
   npm install
   ```

3. **Set up environment variables**
   ```bash
   cp .env.example .env
   ```
   
   Edit `.env` with your configuration:
   ```env
   # Network RPC URLs
   SEPOLIA_URL=https://sepolia.infura.io/v3/YOUR_PROJECT_ID
   MAINNET_URL=https://mainnet.infura.io/v3/YOUR_PROJECT_ID
   POLYGON_URL=https://polygon-rpc.com
   
   # Private key for deployment
   PRIVATE_KEY=your_private_key_here
   
   # API Keys for verification
   ETHERSCAN_API_KEY=your_etherscan_api_key
   POLYGONSCAN_API_KEY=your_polygonscan_api_key
   
   # Optional: Gas reporting
   REPORT_GAS=true
   COINMARKETCAP_API_KEY=your_coinmarketcap_api_key
   ```

## 🚀 Quick Start

### Compile Contracts
```bash
npm run compile
```

### Run Tests
```bash
npm test
```

### Deploy to Local Network
```bash
# Start local node
npm run node

# In another terminal, deploy
npm run deploy:local
```

### Deploy to Testnet
```bash
npm run deploy:sepolia
```

## 🏗 Contract Architecture

### Core Contracts

#### `DisperzoCore.sol`
The main contract handling all bulk transfer operations.

**Key Features:**
- Bulk ERC-20 transfers with fee collection
- Bulk ERC-721 transfers
- Bulk ERC-1155 transfers
- Mixed token standard transfers
- Distribution tracking and management
- Admin controls and emergency functions

#### `IDisperzoCore.sol`
Interface defining all public functions and events.

### Test Contracts

- `TestERC20.sol` - Test ERC-20 token
- `TestERC721.sol` - Test ERC-721 NFT collection
- `TestERC1155.sol` - Test ERC-1155 semi-fungible tokens

## 📖 Usage Examples

### ERC-20 Bulk Transfer

```javascript
const { ethers } = require("hardhat");

async function bulkTransferERC20() {
    const DisperzoCore = await ethers.getContractFactory("DisperzoCore");
    const disperzoCore = await DisperzoCore.attach("CONTRACT_ADDRESS");
    
    const recipients = [
        "0x1234...",
        "0x5678...",
        "0x9abc..."
    ];
    
    const amounts = [
        ethers.parseEther("100"),
        ethers.parseEther("200"),
        ethers.parseEther("300")
    ];
    
    const transfer = {
        token: "0xTOKEN_ADDRESS",
        recipients: recipients,
        amounts: amounts
    };
    
    // Approve tokens first
    const token = await ethers.getContractAt("IERC20", "0xTOKEN_ADDRESS");
    await token.approve(disperzoCore.address, ethers.parseEther("600"));
    
    // Execute bulk transfer
    const tx = await disperzoCore.bulkTransferERC20(
        [transfer],
        "Payroll Distribution",
        "Monthly payroll for team members"
    );
    
    await tx.wait();
    console.log("Bulk transfer completed!");
}
```

### ERC-721 Bulk Transfer

```javascript
async function bulkTransferERC721() {
    const recipients = ["0x1234...", "0x5678..."];
    const tokenIds = [1, 2];
    
    const transfer = {
        token: "0xNFT_ADDRESS",
        recipients: recipients,
        tokenIds: tokenIds
    };
    
    // Approve NFTs
    const nft = await ethers.getContractAt("IERC721", "0xNFT_ADDRESS");
    await nft.setApprovalForAll(disperzoCore.address, true);
    
    // Execute bulk transfer
    const tx = await disperzoCore.bulkTransferERC721(
        [transfer],
        "NFT Airdrop",
        "Exclusive NFT distribution"
    );
    
    await tx.wait();
    console.log("NFT bulk transfer completed!");
}
```

### Mixed Token Transfer

```javascript
async function mixedBulkTransfer() {
    // ERC-20 transfer
    const erc20Transfer = {
        token: "0xTOKEN_ADDRESS",
        recipients: ["0x1234..."],
        amounts: [ethers.parseEther("100")]
    };
    
    // ERC-721 transfer
    const erc721Transfer = {
        token: "0xNFT_ADDRESS",
        recipients: ["0x5678..."],
        tokenIds: [1]
    };
    
    // ERC-1155 transfer
    const erc1155Transfer = {
        token: "0x1155_ADDRESS",
        recipients: ["0x9abc..."],
        tokenIds: [1],
        amounts: [50]
    };
    
    // Execute mixed transfer
    const tx = await disperzoCore.mixedBulkTransfer(
        [erc20Transfer],
        [erc721Transfer],
        [erc1155Transfer],
        "Mixed Distribution",
        "Tokens, NFTs, and collectibles"
    );
    
    await tx.wait();
    console.log("Mixed bulk transfer completed!");
}
```

## 🧪 Testing

### Run All Tests
```bash
npm test
```

### Run Specific Test File
```bash
npx hardhat test test/DisperzoCore.test.js
```

### Run with Coverage
```bash
npm run test:coverage
```

### Test Categories

- **Deployment Tests**: Verify correct initialization
- **ERC-20 Tests**: Bulk token transfers and fee collection
- **ERC-721 Tests**: NFT transfers and ownership verification
- **ERC-1155 Tests**: Semi-fungible token transfers
- **Mixed Transfer Tests**: Multi-standard transfers
- **Admin Function Tests**: Fee management and controls
- **Security Tests**: Access control and emergency functions
- **Edge Case Tests**: Large batches and error conditions

## 🚀 Deployment

### Local Development
```bash
# Start local blockchain
npm run node

# Deploy contracts
npm run deploy:local
```

### Testnet Deployment
```bash
# Deploy to Sepolia
npm run deploy:sepolia

# Deploy to Polygon Mumbai
npx hardhat run scripts/deploy.js --network polygon
```

### Mainnet Deployment
```bash
# Deploy to Ethereum mainnet
npm run deploy:mainnet

# Deploy to Polygon
npx hardhat run scripts/deploy.js --network polygon
```

### Verification
```bash
# Verify on Etherscan
npx hardhat verify --network sepolia CONTRACT_ADDRESS "constructor_arg1" "constructor_arg2"
```

## 🔒 Security

### Security Features

- **Reentrancy Protection**: All external calls protected
- **Access Control**: Owner-only admin functions
- **Pausable**: Emergency pause functionality
- **Fee Limits**: Maximum 5% platform fee
- **Batch Size Limits**: Maximum 1000 recipients per batch
- **Input Validation**: Comprehensive parameter checks
- **Emergency Withdrawal**: Recover stuck tokens

### Audit Considerations

- OpenZeppelin contracts used for security
- Comprehensive test coverage
- Gas optimization without compromising security
- Clear separation of concerns
- Well-documented code

### Best Practices

1. **Always test on testnets first**
2. **Start with small amounts**
3. **Verify contract addresses carefully**
4. **Monitor gas prices for optimal timing**
5. **Keep private keys secure**

## 📚 API Reference

### Core Functions

#### `bulkTransferERC20(ERC20Transfer[], string, string)`
Bulk transfer ERC-20 tokens to multiple recipients.

#### `bulkTransferERC721(ERC721Transfer[], string, string)`
Bulk transfer ERC-721 NFTs to multiple recipients.

#### `bulkTransferERC1155(ERC1155Transfer[], string, string)`
Bulk transfer ERC-1155 tokens to multiple recipients.

#### `mixedBulkTransfer(ERC20Transfer[], ERC721Transfer[], ERC1155Transfer[], string, string)`
Execute mixed transfers across multiple token standards.

### View Functions

#### `getDistribution(uint256)`
Get distribution details by ID.

#### `getDistributionsByCreator(address)`
Get all distributions created by an address.

#### `getPlatformFee()`
Get current platform fee percentage.

#### `getFeeRecipient()`
Get current fee recipient address.

### Admin Functions

#### `setPlatformFee(uint256)`
Set platform fee percentage (owner only).

#### `setFeeRecipient(address)`
Set fee recipient address (owner only).

#### `withdrawFees(address, uint256)`
Withdraw collected fees (owner only).

#### `pause() / unpause()`
Emergency pause/unpause functionality.

