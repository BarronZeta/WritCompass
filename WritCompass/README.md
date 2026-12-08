# Writ Compass

Guild test build 0.8.0-codex for WoW Forever 1.60.1, Interface 16001. Writ Compass helps you choose deliveries, gather supplies and find the next recipient.

## Surveyor’s Atlas

Open `/writ` and choose **Suggestions**. Check destinations to see the proposed delivery order on the Forever continent map. Hover a numbered pin to read its recipients and writs. Deliveries that overlap at this zoom share a pin. Its tooltip lists each visit with the recorded coordinates. **Apply** adds the checked destinations to the planned route. **Start route** begins the trip. Right-clicking the compass opens the remaining active itinerary, and a green pin marks the next recorded delivery. A turn-in updates the map and HUD.

The active itinerary highlights the next recipient, shows their supply status above the list and keeps **Pause**, **Replan remaining stops**, **Open next stop on map** and **View route supplies** within reach. Dashed segments connect consecutive recorded stops in visit order. For an **Area only** delivery, the route lists its zone and leaves a gap in the line. Without client map artwork, the itinerary and shopping list still work.

The Catalog spyglass shows a red-and-gold marker labeled with the recipient's name on the world map. A selected delivery carries the same number as its planner pin. An unselected delivery shows a question mark. With OpenMap's stitched view active, the spyglass centers the recipient once.

## Use

1. Open the planner with `/writ` or right-click the compass. Left-click the compass to open the stop card. On the idle HUD, **My writs** jumps to a continent with an accepted writ if you have one. **Browse catalog** opens the full list for the selected continent.
2. For a trip with writs from your quest log, choose **Catalog → My writs → Add matches → Start route**. **Ready now** shows accepted writs whose confirmed requirements are in your bags. Each filter and the search field change what you see. **All Writs** groups deliveries by zone. Choose a grade and zone, then check or uncheck individual writs. Click the spyglass to inspect the recorded recipient on the in-game zone map. Closing the map returns to the Catalog. Area-only records open the zone without a pin. **Add matches** adds eligible matches throughout the filtered list. **Clear picks** affects the selected continent.
3. In **Suggestions**, sort by **Most reputation**, **Lowest supply cost** or **Travel grade**. Filter by grade, search for a destination or recipient, or enter a maximum spend in gold. Cost is the estimated price of items missing from your bags. A budget includes only routes whose missing items all have quotes. Check any number of routes and click **Apply** to add their deliveries to your picks. Use the mouse wheel or drag the scrollbar to browse long lists. Your checks survive searching and sorting. The stop card shows the current delivery, coordinates, remaining deliveries and estimated reputation. The writ name turns green when the bags contain the delivery items, and red when short. The arrow beneath the card points toward the recipient as you turn and shows direct distance in yards. **Map** opens the recorded pin when available. **Pause** suspends guidance and **Later** moves the current delivery to the end. Turning in the quest advances the route.
4. On the Expedition Seal HUD, **Planner** opens the active itinerary. Choose **View Route Supplies** for the remaining trip. The brass badge shows the current stop. The faded engraving follows the turn-in destination. **Show all supplies** includes items already packed. The planner's **Supplies** tab instead shows materials for your current picks. **Shopping list** opens a scrollable list of shortages grouped into writs and materials. An asterisk marks estimates. **Item details** adds IDs, unit prices and positive last-seen bank counts. Click **Select all** and press Ctrl+C to copy the displayed format. **Back to supplies** returns to the list. Each supply row shows your last-seen bank count and the unit quote when available. Click a row to enter a manual price in gold or clear it to use optional TSM.
5. In **Favorites**, save the selected route by name and load it later with fresh supply and cost estimates.
6. Drag the compass to move it. Click it again to close the card, or use `/writ min`. In **Settings**, adjust the card width, scale, opacity and locking. Use `/writ hud` to show the HUD, `/writ hide` to hide it or `/writ reset` to restore its default position and size.
7. For a fresh installation, place the addon in `Interface/AddOns/WritCompass` and restart the client to discover it. For an update to an already loaded copy, use `/reload`.

## Honest estimates

All 150 writs are included, with 148 published turn-in pins. Tranquil Mechanical Yeti and Cenarion Herb Bag have no published turn-in in the reviewed sources. For either, the Catalog spyglass can use a matching zone marker if the accepted writ is ready to turn in and the client supplies one. Full-catalog quantities are provisional until live objectives confirm them; do not blindly buy the assumed amounts. Reputation is a single faction's base value, with optional bonus percentage. Pouch gold is a low-confidence reported sample estimate that can be edited. Price quotes can be stale; missing quotes never imply free materials. See WritCompass/DATA-SOURCES.md for detailed provenance and limitations.

Routes remain separate by continent. Travel notes currently describe Alliance access. No required companion addons. No automatic purchases, quest interactions or movement. No external API key or desktop program needed.

## Validation

`python -m pip install lupa==2.8`

`python -B scripts/test_writ.py --source WritCompass`

Tests cover data integrity, continent separation, supply aggregation, missing prices, native-objective overrides, repeatable quest status, route ordering, favorites, UI construction, optional API failures and advancement. Mock widget checks and source-layout renders are not in-game visual or API acceptance. Compare native HUD and planner side-by-side against the saved design specification before accepting appearance.

[Public guild test and download](https://github.com/BarronZeta/WritCompass/releases/tag/v0.8.0-guild-test) · [Illustrated player guide](https://github.com/BarronZeta/WritCompass/blob/main/docs/guild-test/GUIDE.md). Original code is GPLv3; bundled Questie-derived data retains its upstream notice. No game artwork/fonts are redistributed; native client assets are referenced by path.

Check writs in the Catalog, then open the world map to their zone. Numbered pins show the planned visit order. A red line connects consecutive recipients within the zone. Hover a pin to see the writs for that recipient. You can preview the path before starting the route.
