# 🚥 ThreatBuddyForever

**ThreatBuddyForever** is a smart, ultra-lightweight, and multi-expansion compatible threat monitoring addon designed for **World of Warcraft (Classic, Cataclysm, and Retail)**.

Instead of forcing you to stare at complex numerical tables, this addon attaches a **clean, high-fidelity threat indicator** directly to the right side of floating enemy health bars (**Nameplates**). This allows you to manage threat across massive combat pulls with a single split-second glance.

---

## 🚀 Key Features

* **Automated Group Role Synchronization:** Natively queries Blizzard's secure group assignment API (`UnitGroupRolesAssigned`). The addon automatically tracks your active dungeon/raid role profile and specializations, instantly swapping color profiles without needing manual clicks:
  * **As a DPS/Healer:** **Green** means you are safe; **Crimson Red** means you have pulled aggro (danger!).
  * **As a Tank:** Inverts automatically! **Green** means you have secure aggro (your goal); **Crimson Red** means a teammate ripped it off you.
* **Clean Threat Indicator:** Keeps the threat-colored percentage uncluttered, with no icon, solid backplate, rim, or extra text shadow.
* **Independent Wisps:** Outside combat, one Darnassus Wisp (display ID 10045) visits enabled, visible player, target, or action-bar frames. When a gatherable herb, mineral vein, quest object, or other interactable object is nearby, the Wisp briefly visits one object before resuming free flight. Detection uses WoW Forever's game-object nameplates (the addon enables the needed soft-target settings on login) and is fully standalone; ProfessionMaster's live minimap scan is an optional fallback. Historical spawn locations are not used. In combat, the Wisp ranks visible mobs by threat status first, then readable threat percentage: lowest for tanks (the next target to select) and highest for non-tanks. If threat data is unavailable, it falls back to the current target or another visible mob. Use `/tbf wisp` to see tank mode and the selected combat target.
  Skinnable corpses are detected from their localized skinning tooltip when a visible corpse nameplate exposes it, or when the corpse is under the mouse cursor. Corpses without a visible nameplate must be hovered.
  When a nameplate's position is restricted, the Wisp follows the plate directly and roaming remains relative to it until its screen position can be read or it visits another object. Rapid camera movement or switching objects may cause visible jumps.
* **Tank Aggro-Loss Emphasis:** Enlarges indicators for enemies targeting a group member when you are tanking but do not have top threat. The addon reports the threat percentage rather than claiming a taunt occurred, since target information alone cannot confirm a taunt.
* **Protected Threat Values:** Protected percentages are sent directly to the text display without threat calculations. Text uses an accessible threat status for role-aware color, checking the separate threat-status API when detailed status is unavailable or protected. If both statuses are protected or unavailable, it remains neutral. When no percentage is available, the indicator shows `--`. Threat-based alerts and scaling require an accessible status.
* **In-Game Automatic Version Synchronization:** Uses addon communication network channels (`C_ChatInfo.SendAddOnMessage`) to cross-reference version hashes via party/raid packets. Automatically alerts players in chat if a teammate is running a newer codebase release.
* **7-Language Support:** Localized at runtime for **English, Portuguese, Spanish, Italian, French, German, and Japanese**.

---

## 🛠️ Configuration Panel

Type `/tbf` in chat to open the customized interface within WoW's native options window. It features a **glowing neon Logo**, an **auto-fitting multi-language layout** to prevent clipped translation labels, and a **Vertical Scrollbar** for smooth navigation:

* **Interactive Controls:** Toggle Neon Glow, Hide While Solo, Allow Solo with Pet, Audio Alerts (with a `Play` button that sizes to its translated label), Target Highlight, and Totem Filter.
* **Tank Test Inversion:** A checkbox that makes the addon treat you as the tank regardless of your spec or assigned role, so colors, alerts, and the combat Wisp use tank logic. Saved per profile and off by default.
* **Wisp Controls:** The Glow checkbox is the master switch. Enable roaming and combat Wisps separately, choose which UI frames the roaming Wisp visits, and set each mode's size. Roaming speed and stop duration are configurable; the Wisp pauses beside each chosen frame. If no enabled roaming destination is visible, the roaming Wisp hides until one is available.
* **Stacked Sliders Configuration:**
  * *Master Size (Scale):* Controls the baseline size of widgets (0.5x to 2.0x).
  * *Target Highlight Size:* Customizes your active target's widget size (1.0x to 2.5x).
  * *Lateral Distance:* Moves the widget from its default position by -100 to +100 pixels; 0 is the default.
  * *Threat Indicator Opacity:* Controls text percentage number fade levels (10% to 100%).

The update interval defaults to 0.08 seconds. Existing saved update intervals remain in effect, although the update-frequency slider has been removed.

---

## ⌨️ Slash Commands

Manage your addon at any time using these chat commands:
* `/tbf` — Opens the scrollable options panel.
* `/tbf test` — Toggles a static test widget at 50% threat in the center of your screen to safely adjust scales.
* `/tbf test tank` or `/tbf test tank lost` — Previews a tank losing aggro, including the enlarged red indicator.
* `/tbf test tank warning` — Previews a tank at 80% threat (orange).
* `/tbf test tank secure` — Previews a tank with secure aggro at 100% (green). Repeat the same tank command or use `/tbf test` to close the preview. These simulations do not change your role or trigger real alerts.
* `/tbf scale [0.5-2.5]` — Swiftly alters the baseline widget scale via chat.
* `/tbf wisp` — Prints Wisp debug info (current target, detected object nameplate, etc.).
* `/tbf reset` — Emergency reset command that re-centers the test frame back to default screen coordinates.

---

## 📦 Installation

1. Download the repository as a `.zip` file.
2. Extract it into your World of Warcraft directory:
   `World of Warcraft\_retail_\Interface\AddOns\` (or `_classic_`, `_classic_era_`)
3. Ensure the folder is named exactly **`ThreatBuddyForever`**.
4. Restart your game and enjoy clean, automated threat tracking!
