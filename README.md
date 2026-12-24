# Supermarket Rush

A Roblox co-op supermarket game. Grab boxes at the delivery crates, stock the shelves, and ring up shoppers at the checkout. Spend coins on upgrades (carry more boxes, earn more coins, run faster).

## What is in this repo

A **snapshot of the game's scripts** (Roblox Studio is the source of truth) plus the icon and thumbnail in `assets/`.
`.server.luau` is a `Script`, `.client.luau` is a `LocalScript`; folders mirror the Studio hierarchy.

- `ReplicatedStorage/StoreConfig` - prices, pay and upgrade formulas shared by server and client
- `ServerScriptService/StoreServer` - player data, shelves, delivery, shopper AI, checkout queue, upgrades
- `StarterPlayer/StarterPlayerScripts/StoreUI` - coins panel, hints, upgrades window, sounds

The store itself (floor, walls, shelves, checkout, queue marks) and the `StoreEvent` RemoteEvent live in the Roblox place and are not exported.

## Game passes

- **2x Coins** (99 Robux) doubles every coin payout.
- **Auto Cashier** (149 Robux) rings up the front customer automatically every 5 seconds.

The owner and Studio get both passes free (`OWNER_TESTS_FREE` in `StoreConfig`) so testing never spends Robux.
