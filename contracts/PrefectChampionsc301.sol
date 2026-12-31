// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

import {GoodBuildContext} from "./goodbuild/GoodBuildContext.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

interface IScores {
    function bestOf(address player) external view returns (uint256);
}

error AlreadySetUp();
error NotForThisWallet();
error CheckTheDetails();
error NotOpenRightNow();
error AlreadyDone();
error NothingToCollect();

abstract contract StudioApp is ReentrancyGuard, GoodBuildContext {
    using SafeERC20 for IERC20;

    IERC20 public immutable gd;
    /// The person this app belongs to: their own wallet, passed in, because GoodBuild's daily contract deploys it.
    address public publisher;
    /// G$ this app holds for people. Never more than its balance.
    uint256 public held;

    event MoneyIn(address indexed from, uint256 amount);
    event MoneyOut(address indexed to, uint256 amount);

    constructor(IERC20 gd_, address publisher_) {
        gd = gd_;
        if (publisher_ != address(0)) _start(publisher_);
    }

    /// Runs only while a pointer to the master is being created: a contract has no code until its creation ends.
    function setUp(address publisher_) external {
        if (address(this).code.length != 0 || publisher_ == address(0)) revert AlreadySetUp();
        _start(publisher_);
    }

    function _start(address publisher_) private {
        publisher = publisher_;
        _begin();
    }

    function _begin() internal virtual {}

    modifier onlyPublisher() {
        if (_msgSender() != publisher) revert NotForThisWallet();
        _;
    }

    function _take(uint256 amount) internal {
        if (amount == 0) revert CheckTheDetails();
        held += amount;
        emit MoneyIn(_msgSender(), amount);
        gd.safeTransferFrom(_msgSender(), address(this), amount);
    }

    function _give(address to, uint256 amount) internal {
        if (amount == 0) return;
        held -= amount;
        emit MoneyOut(to, amount);
        gd.safeTransfer(to, amount);
    }

    function _words(string calldata text) internal pure {
        if (bytes(text).length == 0 || bytes(text).length > 96) revert CheckTheDetails();
    }

    /// Longer writing: a page, a pitch, a message.
    function _long(string calldata text) internal pure {
        if (bytes(text).length == 0 || bytes(text).length > 280) revert CheckTheDetails();
    }

    /// Which records a page holds, newest first: the place after its newest one, and how many it has.
    function _page(uint256 count, uint256 back, uint256 size) internal pure returns (uint256 top, uint256 shown) {
        top = back > count / size ? 0 : count - back * size;
        shown = _min(top, size);
    }

    function _pages(uint256 count, uint256 size) internal pure returns (uint256) { return count == 0 ? 1 : (count + size - 1) / size; }

    function _min(uint256 a, uint256 b) internal pure returns (uint256) {
        return a < b ? a : b;
    }
}

contract PrefectChampionsc301 is StudioApp {
    constructor(IERC20 gd_, address publisher_) StudioApp(gd_, publisher_) {}

    error ThatGameSharesNoScores();

    struct Game { address at; string name; uint256 record; address holder; }
    struct Player { address who; string name; uint256[3] best; uint256 points; }
    struct Look { uint256 time; uint256 runs; bool joined; uint256 myReflex; uint256 count; Game[3] games; Player[] players; }

    uint256 public runs;
    Game[3] private games;
    Player[] private players;
    mapping(address => uint256) private spot;
    /// The built-in game shares its scores the same way the others do.
    mapping(address => uint256) public bestOf;

    function _begin() internal override { (games[0].at, games[0].name) = (address(this), "Quick hands"); }

    function addGame(uint256 slot, string calldata name, address at) external onlyPublisher {
        if (slot != 1 && slot != 2) revert CheckTheDetails();
        _words(name);
        if (at == address(this) || at.code.length == 0) revert ThatGameSharesNoScores();
        try IScores(at).bestOf(address(this)) returns (uint256) {} catch { revert ThatGameSharesNoScores(); }
        games[slot] = Game(at, name, 0, address(0));
        for (uint256 i; i < players.length; ++i) players[i].best[slot] = 0;
    }

    function join(string calldata name) external {
        if (spot[_msgSender()] != 0 || players.length == 100) revert AlreadyDone();
        _words(name);
        players.push();
        Player storage player = players[players.length - 1];
        (player.who, player.name) = (_msgSender(), name);
        spot[_msgSender()] = players.length;
        _refresh(_msgSender());
    }

    /// 1000 minus the milliseconds it took, so faster is higher. It comes from the player's phone, so it's for fun.
    function saveReflex(uint256 score) external {
        if (score == 0 || score > 900) revert CheckTheDetails();
        ++runs;
        if (score > bestOf[_msgSender()]) bestOf[_msgSender()] = score;
        if (spot[_msgSender()] != 0) _refresh(_msgSender());
    }

    function refresh(address who) external {
        if (spot[who] == 0) revert CheckTheDetails();
        _refresh(who);
    }

    function _refresh(address who) private {
        Player storage player = players[spot[who] - 1];
        for (uint256 i; i < 3; ++i) {
            if (games[i].at == address(0)) continue;
            uint256 best = i == 0 ? bestOf[who] : IScores(games[i].at).bestOf(who);
            player.best[i] = best;
            if (best > games[i].record) (games[i].record, games[i].holder) = (best, who);
        }
    }

    function look(address user) external view returns (Look memory v) {
        v.time = block.timestamp;
        v.runs = runs;
        v.joined = spot[user] != 0;
        v.myReflex = bestOf[user];
        v.count = players.length;
        v.games = games;
        v.players = new Player[](players.length);
        for (uint256 i; i < players.length; ++i) {
            v.players[i] = players[i];
            for (uint256 k; k < 3; ++k) if (games[k].record != 0) v.players[i].points += v.players[i].best[k] * 100 / games[k].record;
        }
    }
}
