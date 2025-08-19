const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("DisperzoCore", function () {
    let disperzoCore;
    let testERC20;
    let testERC721;
    let testERC1155;
    let owner;
    let feeRecipient;
    let user1;
    let user2;
    let user3;
    let user4;
    let user5;
    let users;

    const INITIAL_FEE = 100; // 1% fee
    const INITIAL_SUPPLY = 1000000; // 1M tokens
    const TOKEN_AMOUNT = ethers.parseEther("100");
    const NFT_COUNT = 5;

    beforeEach(async function () {
        [owner, feeRecipient, user1, user2, user3, user4, user5, ...users] = await ethers.getSigners();

        // Deploy DisperzoCore
        const DisperzoCore = await ethers.getContractFactory("DisperzoCore");
        disperzoCore = await DisperzoCore.deploy(owner.address, INITIAL_FEE, feeRecipient.address);
        await disperzoCore.waitForDeployment();

        // Deploy test tokens
        const TestERC20 = await ethers.getContractFactory("TestERC20");
        testERC20 = await TestERC20.deploy("Test Token", "TEST", INITIAL_SUPPLY, owner.address);
        await testERC20.waitForDeployment();

        const TestERC721 = await ethers.getContractFactory("TestERC721");
        testERC721 = await TestERC721.deploy("Test NFT", "TNFT", "https://test.com/", owner.address);
        await testERC721.waitForDeployment();

        const TestERC1155 = await ethers.getContractFactory("TestERC1155");
        testERC1155 = await TestERC1155.deploy("https://test1155.com/", owner.address);
        await testERC1155.waitForDeployment();

        // Mint tokens to users for testing
        await testERC20.transfer(user1.address, TOKEN_AMOUNT);
        await testERC20.transfer(user2.address, TOKEN_AMOUNT);
        await testERC20.transfer(user3.address, TOKEN_AMOUNT);

        // Mint NFTs to users
        for (let i = 0; i < NFT_COUNT; i++) {
            await testERC721.mint(user1.address);
        }

        // Mint ERC1155 tokens
        await testERC1155.mint(user1.address, 1, 100, "0x");
        await testERC1155.mint(user1.address, 2, 200, "0x");
    });

    describe("Deployment", function () {
        it("Should set the correct owner", async function () {
            expect(await disperzoCore.owner()).to.equal(owner.address);
        });

        it("Should set the correct platform fee", async function () {
            expect(await disperzoCore.getPlatformFee()).to.equal(INITIAL_FEE);
        });

        it("Should set the correct fee recipient", async function () {
            expect(await disperzoCore.getFeeRecipient()).to.equal(feeRecipient.address);
        });

        it("Should start with 0 distributions", async function () {
            expect(await disperzoCore.getTotalDistributions()).to.equal(0);
        });
    });

    describe("ERC20 Bulk Transfers", function () {
        it("Should successfully transfer ERC20 tokens to multiple recipients", async function () {
            const recipients = [user2.address, user3.address, user4.address];
            const amounts = [
                ethers.parseEther("10"),
                ethers.parseEther("20"),
                ethers.parseEther("30")
            ];

            const transfer = {
                token: await testERC20.getAddress(),
                recipients: recipients,
                amounts: amounts
            };

            const initialBalance1 = await testERC20.balanceOf(user1.address);
            const initialBalance2 = await testERC20.balanceOf(user2.address);
            const initialBalance3 = await testERC20.balanceOf(user3.address);
            const initialBalance4 = await testERC20.balanceOf(user4.address);

            await testERC20.connect(user1).approve(await disperzoCore.getAddress(), ethers.parseEther("100"));

            const tx = await disperzoCore.connect(user1).bulkTransferERC20(
                [transfer],
                "Test Distribution",
                "Test description"
            );

            const receipt = await tx.wait();
            const event = receipt.logs.find(log => 
                log.fragment && log.fragment.name === "ERC20BulkTransfer"
            );

            expect(event).to.not.be.undefined;

            // Check balances after transfer
            expect(await testERC20.balanceOf(user2.address)).to.equal(
                initialBalance2 + ethers.parseEther("10")
            );
            expect(await testERC20.balanceOf(user3.address)).to.equal(
                initialBalance3 + ethers.parseEther("20")
            );
            expect(await testERC20.balanceOf(user4.address)).to.equal(
                initialBalance4 + ethers.parseEther("30")
            );
        });

        it("Should collect platform fees correctly", async function () {
            const recipients = [user2.address];
            const amounts = [ethers.parseEther("100")];

            const transfer = {
                token: await testERC20.getAddress(),
                recipients: recipients,
                amounts: amounts
            };

            await testERC20.connect(user1).approve(await disperzoCore.getAddress(), ethers.parseEther("100"));

            await disperzoCore.connect(user1).bulkTransferERC20(
                [transfer],
                "Test Distribution",
                "Test description"
            );

            // Check fee collection (1% of 100 = 1)
            expect(await disperzoCore.getCollectedFees(await testERC20.getAddress(), feeRecipient.address))
                .to.equal(ethers.parseEther("1"));
        });

        it("Should fail with empty transfers array", async function () {
            await expect(
                disperzoCore.connect(user1).bulkTransferERC20(
                    [],
                    "Test Distribution",
                    "Test description"
                )
            ).to.be.revertedWith("No transfers provided");
        });

        it("Should fail with empty recipients array", async function () {
            const transfer = {
                token: await testERC20.getAddress(),
                recipients: [],
                amounts: []
            };

            await expect(
                disperzoCore.connect(user1).bulkTransferERC20(
                    [transfer],
                    "Test Distribution",
                    "Test description"
                )
            ).to.be.revertedWith("Empty recipients array");
        });

        it("Should fail with mismatched array lengths", async function () {
            const transfer = {
                token: await testERC20.getAddress(),
                recipients: [user2.address, user3.address],
                amounts: [ethers.parseEther("10")]
            };

            await expect(
                disperzoCore.connect(user1).bulkTransferERC20(
                    [transfer],
                    "Test Distribution",
                    "Test description"
                )
            ).to.be.revertedWith("Array length mismatch");
        });
    });

    describe("ERC721 Bulk Transfers", function () {
        it("Should successfully transfer ERC721 tokens to multiple recipients", async function () {
            const recipients = [user2.address, user3.address, user4.address];
            const tokenIds = [1, 2, 3];

            const transfer = {
                token: await testERC721.getAddress(),
                recipients: recipients,
                tokenIds: tokenIds
            };

            await testERC721.connect(user1).setApprovalForAll(await disperzoCore.getAddress(), true);

            const tx = await disperzoCore.connect(user1).bulkTransferERC721(
                [transfer],
                "Test NFT Distribution",
                "Test NFT description"
            );

            const receipt = await tx.wait();
            const event = receipt.logs.find(log => 
                log.fragment && log.fragment.name === "ERC721BulkTransfer"
            );

            expect(event).to.not.be.undefined;

            // Check ownership after transfer
            expect(await testERC721.ownerOf(1)).to.equal(user2.address);
            expect(await testERC721.ownerOf(2)).to.equal(user3.address);
            expect(await testERC721.ownerOf(3)).to.equal(user4.address);
        });

        it("Should fail with mismatched array lengths for ERC721", async function () {
            const transfer = {
                token: await testERC721.getAddress(),
                recipients: [user2.address, user3.address],
                tokenIds: [1]
            };

            await testERC721.connect(user1).setApprovalForAll(await disperzoCore.getAddress(), true);

            await expect(
                disperzoCore.connect(user1).bulkTransferERC721(
                    [transfer],
                    "Test NFT Distribution",
                    "Test NFT description"
                )
            ).to.be.revertedWith("Array length mismatch");
        });
    });

    describe("ERC1155 Bulk Transfers", function () {
        it("Should successfully transfer ERC1155 tokens to multiple recipients", async function () {
            const recipients = [user2.address, user3.address];
            const tokenIds = [1, 2];
            const amounts = [50, 100];

            const transfer = {
                token: await testERC1155.getAddress(),
                recipients: recipients,
                tokenIds: tokenIds,
                amounts: amounts
            };

            await testERC1155.connect(user1).setApprovalForAll(await disperzoCore.getAddress(), true);

            const tx = await disperzoCore.connect(user1).bulkTransferERC1155(
                [transfer],
                "Test ERC1155 Distribution",
                "Test ERC1155 description"
            );

            const receipt = await tx.wait();
            const event = receipt.logs.find(log => 
                log.fragment && log.fragment.name === "ERC1155BulkTransfer"
            );

            expect(event).to.not.be.undefined;

            // Check balances after transfer
            expect(await testERC1155.balanceOf(user2.address, 1)).to.equal(50);
            expect(await testERC1155.balanceOf(user3.address, 2)).to.equal(100);
        });

        it("Should fail with mismatched array lengths for ERC1155", async function () {
            const transfer = {
                token: await testERC1155.getAddress(),
                recipients: [user2.address, user3.address],
                tokenIds: [1],
                amounts: [50, 100]
            };

            await testERC1155.connect(user1).setApprovalForAll(await disperzoCore.getAddress(), true);

            await expect(
                disperzoCore.connect(user1).bulkTransferERC1155(
                    [transfer],
                    "Test ERC1155 Distribution",
                    "Test ERC1155 description"
                )
            ).to.be.revertedWith("Array length mismatch");
        });
    });

    describe("Mixed Bulk Transfers", function () {
        it("Should successfully execute mixed transfers", async function () {
            // Prepare ERC20 transfer
            const erc20Transfer = {
                token: await testERC20.getAddress(),
                recipients: [user2.address],
                amounts: [ethers.parseEther("10")]
            };

            // Prepare ERC721 transfer
            const erc721Transfer = {
                token: await testERC721.getAddress(),
                recipients: [user3.address],
                tokenIds: [1]
            };

            // Prepare ERC1155 transfer
            const erc1155Transfer = {
                token: await testERC1155.getAddress(),
                recipients: [user4.address],
                tokenIds: [1],
                amounts: [25]
            };

            await testERC20.connect(user1).approve(await disperzoCore.getAddress(), ethers.parseEther("10"));
            await testERC721.connect(user1).setApprovalForAll(await disperzoCore.getAddress(), true);
            await testERC1155.connect(user1).setApprovalForAll(await disperzoCore.getAddress(), true);

            const tx = await disperzoCore.connect(user1).mixedBulkTransfer(
                [erc20Transfer],
                [erc721Transfer],
                [erc1155Transfer],
                "Mixed Distribution",
                "Mixed token distribution"
            );

            const receipt = await tx.wait();

            // Check that all transfers were successful
            expect(await testERC20.balanceOf(user2.address)).to.be.gt(0);
            expect(await testERC721.ownerOf(1)).to.equal(user3.address);
            expect(await testERC1155.balanceOf(user4.address, 1)).to.equal(25);
        });
    });

    describe("Distribution Management", function () {
        it("Should create distribution records correctly", async function () {
            const recipients = [user2.address];
            const amounts = [ethers.parseEther("10")];

            const transfer = {
                token: await testERC20.getAddress(),
                recipients: recipients,
                amounts: amounts
            };

            await testERC20.connect(user1).approve(await disperzoCore.getAddress(), ethers.parseEther("10"));

            const tx = await disperzoCore.connect(user1).bulkTransferERC20(
                [transfer],
                "Test Distribution",
                "Test description"
            );

            const receipt = await tx.wait();
            const event = receipt.logs.find(log => 
                log.fragment && log.fragment.name === "DistributionCreated"
            );

            expect(event).to.not.be.undefined;

            // Check distribution details
            const distribution = await disperzoCore.getDistribution(1);
            expect(distribution.creator).to.equal(user1.address);
            expect(distribution.name).to.equal("Test Distribution");
            expect(distribution.description).to.equal("Test description");
            expect(distribution.totalRecipients).to.equal(1);
            expect(distribution.isCompleted).to.be.true;
        });

        it("Should track distributions by creator", async function () {
            const recipients = [user2.address];
            const amounts = [ethers.parseEther("10")];

            const transfer = {
                token: await testERC20.getAddress(),
                recipients: recipients,
                amounts: amounts
            };

            await testERC20.connect(user1).approve(await disperzoCore.getAddress(), ethers.parseEther("10"));

            await disperzoCore.connect(user1).bulkTransferERC20(
                [transfer],
                "Test Distribution",
                "Test description"
            );

            const distributions = await disperzoCore.getDistributionsByCreator(user1.address);
            expect(distributions.length).to.equal(1);
            expect(distributions[0]).to.equal(1);
        });
    });

    describe("Admin Functions", function () {
        it("Should allow owner to set platform fee", async function () {
            const newFee = 200; // 2%
            await disperzoCore.connect(owner).setPlatformFee(newFee);
            expect(await disperzoCore.getPlatformFee()).to.equal(newFee);
        });

        it("Should prevent non-owner from setting platform fee", async function () {
            await expect(
                disperzoCore.connect(user1).setPlatformFee(200)
            ).to.be.revertedWithCustomError(disperzoCore, "OwnableUnauthorizedAccount");
        });

        it("Should allow owner to set fee recipient", async function () {
            await disperzoCore.connect(owner).setFeeRecipient(user1.address);
            expect(await disperzoCore.getFeeRecipient()).to.equal(user1.address);
        });

        it("Should prevent setting zero address as fee recipient", async function () {
            await expect(
                disperzoCore.connect(owner).setFeeRecipient(ethers.ZeroAddress)
            ).to.be.revertedWith("Invalid recipient");
        });

        it("Should allow owner to withdraw fees", async function () {
            // First create a distribution to collect fees
            const recipients = [user2.address];
            const amounts = [ethers.parseEther("100")];

            const transfer = {
                token: await testERC20.getAddress(),
                recipients: recipients,
                amounts: amounts
            };

            await testERC20.connect(user1).approve(await disperzoCore.getAddress(), ethers.parseEther("100"));

            await disperzoCore.connect(user1).bulkTransferERC20(
                [transfer],
                "Test Distribution",
                "Test description"
            );

            // Check that fees were collected correctly
            const collectedFees = await disperzoCore.getCollectedFees(await testERC20.getAddress(), feeRecipient.address);
            expect(collectedFees).to.equal(ethers.parseEther("1")); // 1% of 100

            // Transfer some tokens to the contract so it can withdraw fees
            await testERC20.transfer(await disperzoCore.getAddress(), ethers.parseEther("10"));

            // Now withdraw the fees
            await disperzoCore.connect(owner).withdrawFees(await testERC20.getAddress(), ethers.parseEther("1"));

            expect(await testERC20.balanceOf(feeRecipient.address)).to.equal(ethers.parseEther("1"));
        });

        it("Should allow owner to pause and unpause", async function () {
            await disperzoCore.connect(owner).pause();
            expect(await disperzoCore.paused()).to.be.true;

            await disperzoCore.connect(owner).unpause();
            expect(await disperzoCore.paused()).to.be.false;
        });

        it("Should prevent transfers when paused", async function () {
            await disperzoCore.connect(owner).pause();

            const recipients = [user2.address];
            const amounts = [ethers.parseEther("10")];

            const transfer = {
                token: await testERC20.getAddress(),
                recipients: recipients,
                amounts: amounts
            };

            await testERC20.connect(user1).approve(await disperzoCore.getAddress(), ethers.parseEther("10"));

            await expect(
                disperzoCore.connect(user1).bulkTransferERC20(
                    [transfer],
                    "Test Distribution",
                    "Test description"
                )
            ).to.be.revertedWithCustomError(disperzoCore, "EnforcedPause");
        });
    });

    describe("Emergency Functions", function () {
        it("Should allow owner to emergency withdraw tokens", async function () {
            const withdrawAmount = ethers.parseEther("10");
            await testERC20.transfer(await disperzoCore.getAddress(), withdrawAmount);

            await disperzoCore.connect(owner).emergencyWithdraw(
                await testERC20.getAddress(),
                user1.address,
                withdrawAmount
            );

            expect(await testERC20.balanceOf(user1.address)).to.equal(
                TOKEN_AMOUNT + withdrawAmount
            );
        });

        it("Should prevent non-owner from emergency withdrawing", async function () {
            await expect(
                disperzoCore.connect(user1).emergencyWithdraw(
                    await testERC20.getAddress(),
                    user2.address,
                    ethers.parseEther("10")
                )
            ).to.be.revertedWithCustomError(disperzoCore, "OwnableUnauthorizedAccount");
        });
    });

    describe("Edge Cases", function () {
        it("Should handle zero amounts correctly", async function () {
            const transfer = {
                token: await testERC20.getAddress(),
                recipients: [user2.address],
                amounts: [0]
            };

            await testERC20.connect(user1).approve(await disperzoCore.getAddress(), ethers.parseEther("10"));

            await expect(
                disperzoCore.connect(user1).bulkTransferERC20(
                    [transfer],
                    "Test Distribution",
                    "Test description"
                )
            ).to.be.revertedWith("Zero amount");
        });

        it("Should handle large batch sizes", async function () {
            // Create a batch with a reasonable size for testing
            const batchSize = 100;
            const recipients = [];
            const amounts = [];

            // Generate enough addresses for the batch
            for (let i = 0; i < batchSize; i++) {
                // Create deterministic addresses
                const address = ethers.getCreateAddress({
                    from: owner.address,
                    nonce: i + 1000
                });
                recipients.push(address);
                amounts.push(ethers.parseEther("1"));
            }

            const transfer = {
                token: await testERC20.getAddress(),
                recipients: recipients,
                amounts: amounts
            };

            // Mint enough tokens to user1 and approve
            await testERC20.mint(user1.address, ethers.parseEther("1000"));
            await testERC20.connect(user1).approve(await disperzoCore.getAddress(), ethers.parseEther("1000"));

            // The transaction should succeed
            const tx = await disperzoCore.connect(user1).bulkTransferERC20(
                [transfer],
                "Large Batch Test",
                "Testing large batch"
            );
            
            await tx.wait();
        });

        it("Should fail with batch size exceeding limit", async function () {
            const batchSize = 1001;
            const recipients = [];
            const amounts = [];

            // Generate enough addresses for the batch
            for (let i = 0; i < batchSize; i++) {
                // Create deterministic addresses
                const address = ethers.getCreateAddress({
                    from: owner.address,
                    nonce: i + 1000
                });
                recipients.push(address);
                amounts.push(ethers.parseEther("1"));
            }

            const transfer = {
                token: await testERC20.getAddress(),
                recipients: recipients,
                amounts: amounts
            };

            await testERC20.connect(user1).approve(await disperzoCore.getAddress(), ethers.parseEther("10000"));

            await expect(
                disperzoCore.connect(user1).bulkTransferERC20(
                    [transfer],
                    "Large Batch Test",
                    "Testing large batch"
                )
            ).to.be.revertedWith("Batch too large");
        });
    });
});
