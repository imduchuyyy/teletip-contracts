// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import "openzeppelin/access/Ownable.sol";
import "openzeppelin/utils/cryptography/ECDSA.sol";
import "openzeppelin/utils/cryptography/EIP712.sol";
import "openzeppelin/token/ERC20/utils/SafeERC20.sol";

import "./IUSDC.sol";

contract TeleTip is Ownable {
    using SafeERC20 for IUSDC;

    uint256 public constant FEE_DENOMINATOR = 10000;
    IUSDC public immutable USDC;

    struct TranferAuthorized {
        address from;
        uint256 value;
        uint256 validAfter;
        uint256 validBefore;
        bytes signature;
    }

    uint256 public feePercent;
    address public feeCollector;

    event FeePercentUpdated(uint256 newFeePercent);
    event FeeCollectorUpdated(address newFeeCollector);

    constructor(
        address _owner,
        uint256 _feePercent,
        address _feeCollector,
        address _usdc
    ) Ownable(_owner) {
        feePercent = _feePercent;
        feeCollector = _feeCollector;
        USDC = IUSDC(_usdc);
    }

    function updateFeePercent(uint256 _feePercent) external onlyOwner {
        require(_feePercent <= FEE_DENOMINATOR, "Fee too high");
        feePercent = _feePercent;
        emit FeePercentUpdated(_feePercent);
    }

    function updateFeeCollector(address _feeCollector) external onlyOwner {
        feeCollector = _feeCollector;
        emit FeeCollectorUpdated(_feeCollector);
    }

    function tip(
        TranferAuthorized calldata _transfer,
        address _receiver,
        bytes32 _nonce
    ) external payable {
        uint256 amount = _transfer.value;
        require(amount > 0, "Invalid amount");

        uint256 fee = (amount * feePercent) / FEE_DENOMINATOR;
        bytes32 nonce = keccak256(abi.encode(_receiver, _nonce));

        USDC.receiveWithAuthorization(
            _transfer.from,
            address(this),
            _transfer.value,
            _transfer.validAfter,
            _transfer.validBefore,
            nonce,
            _transfer.signature
        ); // only this contract can call this action

        USDC.transfer(feeCollector, fee);
        USDC.transfer(_receiver, amount - fee);
    }
}
