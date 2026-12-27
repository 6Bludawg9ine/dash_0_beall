// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../dash_0_beall.sol";

contract Sample {
    uint256 public x;
    constructor(uint256 _x) payable { x = _x; }
}

contract Dash0BeallTest is Test {
    dash_0_beall factory;
    address owner = address(0xBEEF);
    address caller = address(0xCA11);
    uint256 fee = 0.01 ether;

    function setUp() public {
        factory = new dash_0_beall(owner, fee);
        vm.deal(caller, 10 ether);
    }

    function testDeployPredictsAddressAndCollectsFee() public {
        bytes memory bytecode = abi.encodePacked(type(Sample).creationCode, abi.encode(uint256(42)));
        bytes32 userSalt = keccak256("One_Beall-1");
        address predicted = factory.computeAddress(caller, userSalt, keccak256(bytecode));
        vm.prank(caller);
        address deployed = factory.deploy{value: fee}(0, userSalt, bytecode);
        assertEq(deployed, predicted);
        assertEq(Sample(deployed).x(), 42);
        assertEq(address(factory).balance, fee);
    }

    function testRevertsWithoutFee() public {
        bytes memory bytecode = type(Sample).creationCode;
        vm.prank(caller);
        vm.expectRevert(bytes("dash_0_beall: Insufficient fee or value supplied"));
        factory.deploy{value: 0}(0, bytes32(uint256(1)), bytecode);
    }

    function testSameSaltDifferentCallerDifferentAddress() public {
        bytes32 userSalt = keccak256("One_Beall-1");
        bytes32 hash = keccak256(type(Sample).creationCode);
        address a = factory.computeAddress(caller, userSalt, hash);
        address b = factory.computeAddress(address(0xD00D), userSalt, hash);
        assertTrue(a != b);
    }

    function testOnlyOwnerSetsFeeAndWithdraws() public {
        vm.prank(caller);
        vm.expectRevert();
        factory.setDeploymentFee(1 ether);
        vm.prank(owner);
        factory.setDeploymentFee(0.02 ether);
        assertEq(factory.deploymentFee(), 0.02 ether);
    }
}
