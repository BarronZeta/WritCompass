# Writ Compass

Plan and follow **Craftsman’s Writ** deliveries in **WoW Forever**. Choose writs from your quest log or the catalog, see which supplies are missing, and follow a numbered route on the world map. The Expedition Seal compass shows your next recipient, writ, coordinates, and estimated reputation remaining.

**[Download the guild-test ZIP](https://github.com/BarronZeta/WritCompass/releases/download/v0.8.0-guild-test/WritCompass-0.8.0-codex.zip)** · **[Illustrated player guide](docs/guild-test/GUIDE.md)** · **[Report an issue](https://github.com/BarronZeta/WritCompass/issues)**

![The in-game Writ Compass planner displaying an Eastern Kingdoms route and the materials missing from bags](docs/guild-test/images/route-supplies.jpg)

*Route Supplies lists what’s missing from your bags for the remaining stops. Click **Shopping list** to copy the items you still need.*

## Start your first trip

1. Extract the release ZIP into `_forever_/Interface/AddOns/`. You should end up with `AddOns/WritCompass/WritCompass.toc`.
2. Restart WoW Forever, enable **Writ Compass** at character selection, and type **`/writ`** in game.
3. Choose **Catalog → My Writs**, check the deliveries you want, and click **Start Route**. Left-click the compass for stop details. Right-click it to open the planner.

## Feature gallery

### Pick writs and inspect a turn-in

Filter the **Catalog** by zone or travel grade. Check a writ to add it to your plan, or click its spyglass to inspect the recipient on the in-game map.

![In-game catalog showing Elixir of Ogre’s Strength selected, with the spyglass beside its checkbox](docs/guild-test/images/catalog.jpg)

### Compare suggested routes

See the reputation gain and estimated missing-supply cost side by side. Choose **Most reputation** or **Lowest supply cost**, check the destinations you want, then click **Apply**.

![In-game Suggestions list comparing Thorium Point, Booty Bay, and other destinations by reputation and supply cost](docs/guild-test/images/suggestions.jpg)

### Read the active itinerary

The highlighted row is your next delivery. The numbered pins and dashed line show the order of visits. Here, the first stop is the Webbed Mudsnout Gnoll in Hillsbrad Foothills.

![Delivery list and route map details from the same in-game itinerary, with stop one highlighted and its pin shown in green](docs/guild-test/images/active-itinerary.jpg)

### Follow the Expedition Seal compass

Left-click the compass to see the recipient, delivery item, coordinates, and remaining reputation. The item name turns red when you’re short and green when it’s packed. The arrow gives your bearing and distance.

![Expedition Seal stop card for Caretaker Alen with the missing Goblin Jumper Cables XL in red and the waypoint arrow below](docs/guild-test/images/stop-card.png)

*This HUD preview uses the installed artwork. The planner pictures above are in-game captures.*

## Compatibility and testing

Guild test **0.8.0-codex** targets WoW Forever 1.60.1, Interface 16001. Writ Compass works standalone. TradeSkillMaster supplies optional prices and TomTom can provide an additional waypoint. Alliance travel notes are included. Quantities can be provisional until a writ is accepted.

For a bug report, include the writ, zone, addon version, and steps to reproduce it. A cropped picture helps with layout issues. [Open an issue](https://github.com/BarronZeta/WritCompass/issues).

## Source and credits

The installable addon is in `WritCompass/`. The catalog and artwork build inputs are in `data/` and `design/`, with build scripts and offline checks in `scripts/`. Original addon code is licensed under GPLv3. Catalog provenance and the upstream historical licensing notice are included. [License](LICENSE.md) · [Data sources](WritCompass/DATA-SOURCES.md) · [Upstream notice](WritCompass/UPSTREAM-LICENSE.md)
