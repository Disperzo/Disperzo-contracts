const { ethers } = require("hardhat");

async function main() {
    console.log("🚀 Starting Disperzo deployment...");

    // Get deployer account
    const [deployer] = await ethers.getSigners();
    console.log("📋 Deploying contracts with account:", deployer.address);
    console.log("💰 Account balance:", ethers.formatEther(await ethers.provider.getBalance(deployer.address)), "ETH");

    // Configuration
    const INITIAL_FEE = 100; // 1% fee (100 basis points)
    const FEE_RECIPIENT = deployer.address; // Initially set to deployer, can be changed later

    console.log("\n📊 Deployment Configuration:");
    console.log("   Initial Platform Fee:", INITIAL_FEE, "basis points (1%)");
    console.log("   Fee Recipient:", FEE_RECIPIENT);

    try {
        // Deploy DisperzoCore
        console.log("\n🔨 Deploying DisperzoCore...");
        const DisperzoCore = await ethers.getContractFactory("DisperzoCore");
        const disperzoCore = await DisperzoCore.deploy(
            deployer.address, // owner
            INITIAL_FEE,      // initial fee
            FEE_RECIPIENT     // fee recipient
        );

        await disperzoCore.waitForDeployment();
        const disperzoCoreAddress = await disperzoCore.getAddress();

        console.log("✅ DisperzoCore deployed to:", disperzoCoreAddress);

        // Verify deployment
        console.log("\n🔍 Verifying deployment...");
        
        const owner = await disperzoCore.owner();
        const platformFee = await disperzoCore.getPlatformFee();
        const feeRecipient = await disperzoCore.getFeeRecipient();
        const totalDistributions = await disperzoCore.getTotalDistributions();

        console.log("   Owner:", owner);
        console.log("   Platform Fee:", platformFee.toString(), "basis points");
        console.log("   Fee Recipient:", feeRecipient);
        console.log("   Total Distributions:", totalDistributions.toString());

        // Verify all values are correct
        if (owner !== deployer.address) {
            throw new Error("Owner not set correctly");
        }
        if (platformFee !== BigInt(INITIAL_FEE)) {
            throw new Error("Platform fee not set correctly");
        }
        if (feeRecipient !== FEE_RECIPIENT) {
            throw new Error("Fee recipient not set correctly");
        }
        if (totalDistributions !== 0n) {
            throw new Error("Initial distribution count should be 0");
        }

        console.log("✅ All deployment parameters verified successfully!");

        // Deploy test tokens for testing (only on testnets/local)
        const network = await ethers.provider.getNetwork();
        let testERC20Address, testERC721Address, testERC1155Address;
        
        if (network.chainId !== 1n) { // Not mainnet
            console.log("\n🧪 Deploying test tokens for testing...");
            
            // Deploy TestERC20
            const TestERC20 = await ethers.getContractFactory("TestERC20");
            const testERC20 = await TestERC20.deploy(
                "Test USDC",
                "tUSDC",
                1000000, // 1M tokens
                deployer.address
            );
            await testERC20.waitForDeployment();
            testERC20Address = await testERC20.getAddress();
            console.log("   TestERC20 deployed to:", testERC20Address);

            // Deploy TestERC721
            const TestERC721 = await ethers.getContractFactory("TestERC721");
            const testERC721 = await TestERC721.deploy(
                "Test NFT Collection",
                "tNFT",
                "https://test.com/metadata/",
                deployer.address
            );
            await testERC721.waitForDeployment();
            testERC721Address = await testERC721.getAddress();
            console.log("   TestERC721 deployed to:", testERC721Address);

            // Deploy TestERC1155
            const TestERC1155 = await ethers.getContractFactory("TestERC1155");
            const testERC1155 = await TestERC1155.deploy(
                "https://test1155.com/metadata/",
                deployer.address
            );
            await testERC1155.waitForDeployment();
            testERC1155Address = await testERC1155.getAddress();
            console.log("   TestERC1155 deployed to:", testERC1155Address);
        }

        // Print deployment summary
        console.log("\n🎉 Deployment Summary:");
        console.log("   Network:", network.name, `(Chain ID: ${network.chainId})`);
        console.log("   DisperzoCore:", disperzoCoreAddress);
        
        if (network.chainId !== 1n) {
            console.log("   TestERC20:", testERC20Address);
            console.log("   TestERC721:", testERC721Address);
            console.log("   TestERC1155:", testERC1155Address);
        }

        console.log("\n📝 Next Steps:");
        console.log("   1. Verify contracts on block explorer");
        console.log("   2. Set up frontend integration");
        console.log("   3. Configure fee recipient if needed");
        console.log("   4. Test with small amounts first");

        // Save deployment info to file
        const deploymentInfo = {
            network: network.name,
            chainId: network.chainId.toString(),
            deployer: deployer.address,
            deploymentTime: new Date().toISOString(),
            contracts: {
                disperzoCore: disperzoCoreAddress,
                ...(network.chainId !== 1n && {
                    testERC20: testERC20Address,
                    testERC721: testERC721Address,
                    testERC1155: testERC1155Address
                })
            },
            configuration: {
                initialFee: INITIAL_FEE,
                feeRecipient: FEE_RECIPIENT
            }
        };

        const fs = require('fs');
        const deploymentPath = `deployments/deployment-${network.chainId}-${Date.now()}.json`;
        
        // Ensure deployments directory exists
        if (!fs.existsSync('deployments')) {
            fs.mkdirSync('deployments');
        }
        
        fs.writeFileSync(deploymentPath, JSON.stringify(deploymentInfo, null, 2));
        console.log(`\n💾 Deployment info saved to: ${deploymentPath}`);

    } catch (error) {
        console.error("❌ Deployment failed:", error);
        process.exit(1);
    }
}

// Handle script execution
main()
    .then(() => process.exit(0))
    .catch((error) => {
        console.error("❌ Unhandled error:", error);
        process.exit(1);
    });
