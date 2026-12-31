// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, Actor} from "@goodbuild/Test.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

interface PaymentObserver { function onFixturePayment() external; }

contract CallbackDollar is ERC20 {
    PaymentObserver private observer;
    uint256 public callbacks;

    constructor() ERC20("Test Dollar", "TEST") {}
    function mint(address to, uint256 amount) external { _mint(to, amount); }
    function observe(PaymentObserver next) external { observer = next; }

    function _update(address from, address to, uint256 amount) internal override {
        super._update(from, to, amount);
        PaymentObserver next = observer;
        if (address(next) != address(0)) {
            delete observer;
            ++callbacks;
            next.onFixturePayment();
        }
    }
}

import {PrefectChampionsc301} from "../PrefectChampionsc301.sol";

contract PrefectChampionsc301Test is Test, PaymentObserver {
    CallbackDollar private gd;
    PrefectChampionsc301 private app;
    Actor private guest;
    Actor private another;
    bool private nestedBlocked;

    function setUp() public {
        gd = new CallbackDollar();
        app = new PrefectChampionsc301(gd, address(this));
        guest = newActor();
        another = newActor();
        gd.mint(address(this), 10000 ether);
        gd.mint(address(guest), 10000 ether);
        gd.approve(address(app), 10000 ether);
        app.join("Ada");
    }

    function testExploitUnauthorizedCall() public {
        expectRevert(guest, address(app), abi.encodeCall(app.addGame, (1, "Mine", address(gd))), "only the owner links games");
        expectRevert(guest, address(app), abi.encodeCall(app.refresh, (address(guest))), "only players have a line");
        try app.addGame(1, "Not a game", address(gd)) { assertTrue(false, "a game with no scores is refused"); } catch {}
    }

    function testExploitReentrancy() public {
        gd.observe(this);
        app.saveReflex(500);
        assertEq(gd.callbacks(), 0, "a free tap moves no G$");
        assertTrue(!nestedBlocked, "nothing called back in");
        assertEq(gd.balanceOf(address(app)), 0, "the app holds no G$");
    }

    function onFixturePayment() external {
        require(msg.sender == address(gd));
        nestedBlocked = true;
    }

    function testOwnerIsTheWalletPassedIn() public {
        assertEq(app.publisher(), address(this), "the wallet passed in is the publisher");
    }

    
}
