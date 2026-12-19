# Magma Core – Store Listing

Copy-paste text for Google Play Console and App Store Connect.
The images and PDFs listed below are in this folder.

---

## Shared facts

| | |
|---|---|
| App name | Magma Core – Shape the Earth's Core |
| Android package | `com.magmapuzzle.lavaflow.coregame` |
| iOS bundle ID | `com.libaasmahal.magmacore` |
| Version | 1.0.0 (build 1) |
| Price | Free. No ads, no in-app purchases |
| Data collected | None. Fully offline, no internet permission |
| Age | Everyone / 4+ |
| Privacy Policy | `legal/privacy_policy.pdf` (also in the app: Settings › Privacy Policy) |
| Terms of Service | `legal/terms_of_service.pdf` (also in the app: Settings › Terms of Service) |
| Availability | All countries **except China mainland** |

**Both stores need a privacy policy URL** (a public web page; a PDF on your computer is not enough). Upload `legal/privacy_policy.html` to any host, for example GitHub Pages, and paste the link. The contact line in the policy says "developer contact email shown on the store page", so the store listing must show a working support email.

---

## Google Play

**App name (30 max)**
```
Magma Core: Shape the Core
```

**Short description (80 max)**
```
Guide flowing magma through rock, ice and crystal caves to wake the Earth's core
```

**Full description (4000 max)**
```
Deep below the crust, the Earth's core has gone cold. Only you can bring it back to life.

Swipe to send a glowing stream of magma through underground tunnels. Magma keeps flowing until something stops it, so every swipe counts. Plan your path, melt what stands in your way and pour the heat into the core.

🔥 100 HAND-TUNED LEVELS
Five worlds, twenty levels each. Every single level is checked by a solver, so every puzzle has a solution.
• Underground Beginning – learn how the magma flows
• Crystal Caverns – collect energy crystals to open lava gates
• Frozen Depths – melt through ice and avoid cooling zones
• Volcanic Tunnels – ride pressure vents and dodge cold drips
• Earth's Core – every trick at once

💎 SIMPLE TO LEARN, HARD TO MASTER
• Swipe up, down, left or right
• Melt rocks and ice to carve new paths
• Watch your heat: cooling zones drain it fast
• Collect every crystal and finish within par for three stars

🌋 RELAXING AND BEAUTIFUL
• Glowing lava, steam, sparks and smooth animations
• Original music and sound effects
• Restart instantly, no timers, no lives, no waiting

🔒 PLAYS ANYWHERE, RESPECTS YOU
• Works fully offline – no internet needed
• No ads, no in-app purchases
• No account, no data collection, no tracking
• Your progress is saved only on your device

Separate music and sound volume, mute, vibration, tips and a reduced-effects mode are all in Settings.

Shape the Earth's core – one swipe at a time.
```

**Category:** Game › Puzzle
**Tags (pick up to 5):** Puzzle, Brain games, Logic, Casual, Offline
**Contact email:** your support email (required, shown publicly)
**Privacy policy URL:** hosted `privacy_policy.html` link

**Graphics**
| Asset | File | Size |
|---|---|---|
| App icon | `android/icon_512.png` | 512×512 |
| Feature graphic | `android/feature_graphic_1024x500.png` | 1024×500 |
| Phone screenshots | `android/screenshots/phone/01–08.png` | 1080×1920 |
| 10" tablet screenshots | `android/screenshots/tablet_10/01–08.png` | 1600×2560 |
| 7" tablet screenshots | the same `tablet_10` files work | 1600×2560 |

**App content answers**
- Privacy policy: hosted URL as above
- Ads: **No, my app does not contain ads**
- App access: **All functionality is available without special access**
- Content rating (IARC questionnaire): category *Game*. Answer **No** to violence, fear, sexuality, language, controlled substances, gambling, user interaction, sharing location, digital purchases. Expected result: **Everyone / PEGI 3**
- Target audience: **13+** (choosing under-13 groups adds Families policy requirements; the game is suitable, but pick it only if you want to be in the Families program)
- Data safety: **No data collected, no data shared.** Data encrypted in transit: not applicable (no data sent). Deletion: not applicable
- Government app: No. Financial features: None. Health: No. News: No
- Countries: all, except China is not on Play anyway

---

## Apple App Store

**Name (30 max)**
```
Magma Core: Shape the Core
```

**Subtitle (30 max)**
```
Swipe lava puzzle adventure
```

**Promotional text (170 max)**
```
Swipe glowing magma through rock, ice and crystal caves. 100 solvable levels, 5 worlds, fully offline. No ads, no tracking, no account.
```

**Description** – use the same full description as Google Play (above).

**Keywords (100 max, comma separated, no spaces)**
```
lava,puzzle,magma,swipe,logic,brain,offline,slide,maze,crystal,volcano,core,earth,casual,relax,ice
```

**Categories:** Primary **Games › Puzzle**, secondary **Games › Casual**

**Age rating:** answer **None** to every item. Expected result: **4+**

**App Privacy (nutrition label):** **Data Not Collected**

**Export compliance:** already answered in Info.plist (`ITSAppUsesNonExemptEncryption = NO`)

**Support URL / Marketing URL:** a page you control (GitHub Pages works); the privacy policy URL is also required

**Copyright:** `2026 Libaas Mahal`

**Screenshots**
| Device | Folder | Size |
|---|---|---|
| iPhone 6.9" (required) | `ios/screenshots/iphone_6.9/01–08.png` | 1320×2868 |
| iPad 13" (required, app supports iPad) | `ios/screenshots/ipad_13/01–08.png` | 2064×2752 |

App Store Connect scales these down for the smaller iPhone and iPad sizes.

**Availability:** Pricing and Availability › untick **China mainland**.

---

## Screenshot captions (order)

1. Swipe to guide the magma – It flows until something stops it
2. Collect energy crystals – Power up ancient lava gates
3. Melt rock and ice – Carve new paths through the depths
4. Vents, drips & more – New tricks in every world
5. Activate the Core – Earn three stars on every level
6. 100 levels, 5 worlds – From the crust to the Earth's core
7. Shape the Earth's Core – Offline • No ads • No tracking
8. Every level is solvable – Relaxing puzzles, real challenge

Regenerate everything with `python3 tool/make_store_art.py` and `dart run tool/make_legal.dart` (see RELEASE.md).
