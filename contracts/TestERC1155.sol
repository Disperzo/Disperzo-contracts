// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC1155/ERC1155.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title TestERC1155
 * @dev Test ERC1155 token for Disperzo testing
 */
contract TestERC1155 is ERC1155, Ownable {
    string private _baseTokenURI;

    constructor(
        string memory baseTokenURI,
        address initialOwner
    ) ERC1155(baseTokenURI) Ownable(initialOwner) {
        _baseTokenURI = baseTokenURI;
    }

    function mint(
        address to,
        uint256 id,
        uint256 amount,
        bytes memory data
    ) external onlyOwner {
        _mint(to, id, amount, data);
    }

    function mintBatch(
        address to,
        uint256[] memory ids,
        uint256[] memory amounts,
        bytes memory data
    ) external onlyOwner {
        _mintBatch(to, ids, amounts, data);
    }

    function setURI(string memory newuri) external onlyOwner {
        _setURI(newuri);
    }
}
