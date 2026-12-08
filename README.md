# Writ Compass

Plan and follow **Craftsman’s Writ** deliveries in **WoW Forever**. Choose writs from your quest log or the catalog, see which supplies are missing, and follow a numbered route on the world map. The Expedition Seal compass shows your next recipient, writ, coordinates, and estimated reputation remaining.

**[Download the guild-test ZIP](https://github.com/BarronZeta/WritCompass/releases/download/v0.8.0-guild-test/WritCompass-0.8.0-codex.zip)** · **[Illustrated player guide](docs/guild-test/GUIDE.md)** · **[Report an issue](https://github.com/BarronZeta/WritCompass/issues)**

![The in-game Writ Compass planner displaying an Eastern Kingdoms route and the materials missing from bags](docs/guild-test/images/route-supplies.jpg)

## Start your first trip

1. Extract the release ZIP into `_forever_/Interface/AddOns/`. You should end up with `AddOns/WritCompass/WritCompass.toc`.
2. Restart WoW Forever, enable **Writ Compass** at character selection, and type **`/writ`** in game.
3. Choose **Catalog → My Writs**, check the deliveries you want, and click **Start Route**. Left-click the compass for stop details. Right-click it to open the planner.

## What to try

- **Plan around your bags.** Sort suggested destinations by reputation or estimated supply cost. Check several and click **Apply** to add them to your plan.
- **Find the recipient.** Click a catalog spyglass to inspect a turn-in or open the full-screen zone map to see your route. The catalog contains 150 writs across 30 known turn-in zones. Two writs still have unresolved destinations.
- **Shop for the trip.** From the HUD, choose **Planner → View Route Supplies**. The shopping list shows the shortfall for the remaining stops.
- **Follow the compass.** The stop card shows the delivery item in green when packed and red when short. The waypoint arrow updates as you turn. Turning in the quest advances the trip.

## Compatibility and testing

Guild test **0.8.0-codex** targets WoW Forever 1.60.1, Interface 16001. Writ Compass works standalone. TradeSkillMaster supplies optional prices and TomTom can provide an additional waypoint. Alliance travel notes are included. Quantities can be provisional until a writ is accepted.

For a bug report, include the writ, zone, addon version, and steps to reproduce it. A cropped picture helps with layout issues. [Open an issue](https://github.com/BarronZeta/WritCompass/issues).

## Source and credits

The installable addon is in `WritCompass/`. The catalog and artwork build inputs are in `data/` and `design/`, with build scripts and offline checks in `scripts/`. Original addon code is licensed under GPLv3. Catalog provenance and the upstream historical licensing notice are included. [License](LICENSE.md) · [Data sources](WritCompass/DATA-SOURCES.md) · [Upstream notice](WritCompass/UPSTREAM-LICENSE.md)
