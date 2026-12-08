# Writ Compass field guide

Writ Compass helps you turn a bag of Craftsman’s Writs into a delivery trip. Choose the writs, check what you still need to buy, and follow the compass to each recipient. This guild test is for **WoW Forever, Interface 16001**. TradeSkillMaster can supply prices and TomTom can provide waypoints. Both are optional.

## Install

1. Download **[WritCompass-0.8.0-codex.zip](https://github.com/BarronZeta/WritCompass/releases/download/v0.8.0-guild-test/WritCompass-0.8.0-codex.zip)** from the guild-test release.
2. Extract the ZIP into your Forever client’s `_forever_/Interface/AddOns/` folder. The finished path should be `_forever_/Interface/AddOns/WritCompass/WritCompass.toc`.
3. Start or restart the client. At character selection, open **AddOns** and enable **Writ Compass**. Log in and type **`/writ`**. If the command is unknown, first check for an extra folder between `AddOns` and `WritCompass.toc`.

## Make your first delivery route

1. In **Catalog**, choose a continent and click **My Writs** to see matches from your quest log. **All Writs** lets you plan ahead. Filter by grade or zone, or type part of a writ or recipient name.
2. **Check** each writ you want on the route. **Add Matches** selects eligible results across the filtered list. Click the **spyglass** beside a checkbox to inspect the recipient on the world map. Closing the map returns you to the catalog.
3. Click **Start Route**. Left-click the compass icon to see the first stop. Right-click it to return to the planner.

![In-game catalog showing the grade and zone filters and a separate checkbox and spyglass beside each writ](images/catalog.jpg)

## Find a route by reputation or cost

Open **Suggestions** and choose **Most reputation** or **Lowest supply cost**. The cost estimate uses materials missing from your bags. You can limit the results by travel grade or maximum spend in gold. Check the destinations you want, then click **Apply** to add them to the planned route. You can inspect its numbered pins and connecting lines on the zone map before clicking **Start Route**. Lines show the order of stops. Follow paths and terrain in game.

## Shop for the active trip

On the open stop card, click **Planner → View Route Supplies**. This view follows the remaining deliveries, even if you have since selected different writs in the catalog. The **Supplies** tab on its own shows supplies for your current picks.

Each row shows the shortfall, what you have in bags, and the last recorded bank count. **Shopping list** builds a text list. Click **Select all**, then press **Ctrl+C** to copy it. If an item is unpriced, you can enter a unit price in the item details. Accepting a writ lets its live objectives confirm the required quantities. Check those quantities before a large purchase.

![In-game Route Supplies screen with item shortages on the left, the numbered itinerary on the right, and Shopping list at the bottom](images/route-supplies.jpg)

## Follow the compass

The badge shows your stop number. Below it are the zone, recipient, writ, coordinates, remaining stops, and estimated reputation. The writ name is **green** when your bags cover the delivery items and **red** when you are short. The faded engraving follows the turn-in destination. The red-and-gold arrow shows the bearing and distance when the client can locate the recipient.

![Offline preview of the installed Expedition Seal artwork showing Caretaker Alen, the delivery item, four controls, and the red waypoint arrow](images/stop-card.png)

*Expedition Seal HUD preview rendered from the installed artwork. The catalog and supplies pictures above were captured in game.*

| Control | What it does |
| --- | --- |
| **Map** | Opens the next recipient’s recorded location. |
| **Pause / Resume** | Suspends or resumes guidance for the active trip. |
| **Later** | Moves the current delivery to the end of the trip. |
| **Planner** | Opens the active itinerary and its supplies shortcut. |

Turning in the quest advances the route. Arriving at the pin alone keeps the current stop active. The catalog has published positions for 148 of 150 writs. **Cenarion Herb Bag** and **Tranquil Mechanical Yeti** have unresolved destinations. Their spyglasses can use a matching marker if the client supplies one for a ready writ.

## Move or recover the HUD

Drag the compass icon while unlocked. **Settings** controls its lock, width, scale, and opacity. Use `/writ hud` to show a hidden compass, `/writ min` to fold it back to the icon, or `/writ reset` to restore the default HUD placement and sizing.

## Report a guild-test issue

Open a [GitHub issue](https://github.com/BarronZeta/WritCompass/issues). Include the addon version, writ name, zone, what you clicked, what you expected, and what happened. For a misplaced pin, include the recipient and observed zone coordinates. For a layout issue, include your HUD scale and a screenshot cropped to the addon.
