# Harvest Keep

A portrait, endless arcade game for iOS 17+. Harvest wheat, stack it on your back, sell it at the machine, and spend the coins on defenders and castle upgrades while every enemy wave gets a little harder.

Swift + SpriteKit, StoreKit 2 for gem packs, Remove Ads and skins, and Google AdMob for interstitial and rewarded video ads. There is no server, account or custom API: gems, purchases, settings and the best score are saved on the device. All art is drawn in code. The whole game works offline; only ads and purchases need a connection.

## Run it (Xcode only, no XcodeGen)

You need a Mac with Xcode 26 or newer. Apple only accepts uploads built with Xcode 26 and its iOS 26 SDK or later. The game itself still runs on iOS 17.

1. Clone the repository:
   ```
   git clone <repository-url>
   ```
2. Double-click `HarvestKeep.xcodeproj` in the cloned folder.
3. At the top of the Xcode window, choose the **HarvestKeep** scheme and any iPhone simulator.
4. The first time, wait until Xcode has downloaded the Google Mobile Ads package (bottom left, or **File > Packages > Resolve Package Versions**). This needs an internet connection.
5. Press **Cmd + R**.

Started this way, the gem shop uses the prices in `Config/HarvestKeep.storekit`. Purchases are fake and free. Ads are Google's test ads. When nothing can be loaded, for example offline, Debug builds show a pretend shop and a mock ad instead. Neither is part of a Release build.

### On a real iPhone

1. In Xcode, open **Settings > Accounts** and add your Apple Account. A free one works.
2. Click the blue **HarvestKeep** project icon, select the **HarvestKeep** target, then open **Signing & Capabilities**.
3. Keep **Automatically manage signing** on and choose your own **Team**.
4. Change **Bundle Identifier** from `com.example.harvestkeep` to something unique, such as `com.yourname.harvestkeep`.
5. Connect the iPhone, select it at the top of the window and press **Cmd + R**.
6. If the phone asks, turn on **Settings > Privacy & Security > Developer Mode**, then trust your developer certificate in **Settings > General > VPN & Device Management**.

Choosing a team changes `project.pbxproj`. Don't commit that change if you share the repository.

Haptics only work on a real iPhone.

## How to play

- Drag anywhere to move. The hero cuts ripe wheat automatically.
- The stack holds 20 bundles at first, then shows **MAX**. The field and the stack grow at waves 4, 7, 10 and 14, up to 50 bundles.
- Stand in the dashed square to turn bundles into coins.
- The bottom row buys five soldiers: Militia, Archer, Guardian, Alchemist (splash damage) and Healer. The row above has castle repairs and upgrades.
- **Guard / Attack** switches the army between holding the castle and moving up the roads.
- Tap a soldier to control it. It hits harder and faster, while the farmer works alone at 65% speed. The pickaxe button switches back.
- Fallen enemies drop coins. They fly to you at the end of every wave, and you harvest twice as fast for 3 seconds.
- Delivering 80, 220 and 420 bundles grows the village. Each step builds an archer tower that shoots on its own and adds army places, and levels 2 and 3 open another enemy road.
- In wave 30 a second farmer joins. They harvest and deliver on their own until the run ends. The army limit rises to 30 soldiers in the same wave.
- Every 10th wave brings a boss, announced by a horn.
- Rainy evenings come and go. They only change the look.
- Every castle upgrade changes how the castle looks, from a timber fort to a marble castle with golden roofs.
- Every 10 waves your people and the arriving enemies change their look, and your soldiers get 25% stronger.
- The five round buttons are skills. They cost gems: Frost nova, Meteor rain, Battle rage, Gold rush and Magic shield. The first use of each one shows an explanation.
- When the castle drops to 25% health, the game pauses once per run and offers extra troops for gems, or 3 militia and a small repair for watching a video. The video offer only appears when a video has loaded.
- You start with 150 gems. A daily gift brings 5 more once per calendar day, or 10 when you choose to watch a video. Playing doesn't earn gems. More are sold in the gem shop.
- Under **Extras**, the shop sells Remove Ads, a festival look for the farmer and a frost look for the castle. Skins change looks only and can be taken off again. **Restore purchases** brings all of these back.
- **Settings**, on the pause card, holds sound, reminders and the privacy policy.
- After the first finished run that reaches wave 5, the game asks once whether it may send reminders.
- When you are short of gems, a skill can also be paid with a video, twice per run.
- When the castle falls, a video can bring it back once per run. Otherwise tap **Replay**. Tapping anywhere else does nothing. Coins, troops and upgrades reset. Gems and the best score stay.

## Go live

The project ships with Google's public test ad IDs and placeholder product IDs. Nobody earns money until you swap them. All of them are in one file, **`Config/Info.plist`**.

### 1. Bundle ID and signing

In the **HarvestKeep** target under **Signing & Capabilities**, choose your **Team** and change `com.example.harvestkeep` to your own bundle ID. Register the same ID when you create the app in [App Store Connect](https://appstoreconnect.apple.com).

### 2. AdMob

1. In [AdMob](https://admob.google.com), add an iOS app and create two ad units: one **Interstitial** and one **Rewarded**.
2. In `Config/Info.plist`, replace these three values:

| Key | Test value to replace | Looks like |
| --- | --- | --- |
| `GADApplicationIdentifier` | `ca-app-pub-3940256099942544~1458002511` | App ID, with a `~` |
| `HarvestKeepMonetization > InterstitialAdUnitID` | `ca-app-pub-3940256099942544/4411468910` | Ad unit ID, with a `/` |
| `HarvestKeepMonetization > RewardedAdUnitID` | `ca-app-pub-3940256099942544/1712485313` | Ad unit ID, with a `/` |

3. In AdMob under **Privacy & messaging**, publish a European regulations message. The game asks for consent where it is required. Until such a message exists, players there may see no ads.
4. Never tap your own live ads. Register your iPhone as a [test device](https://developers.google.com/admob/ios/test-ads) first.

The app must always contain a valid `GADApplicationIdentifier`, or the ads SDK stops it at launch. To turn ads off, leave `InterstitialAdUnitID` and `RewardedAdUnitID` empty.

What the video gives is `LastStandConfig.videoReward` in `Sources/Config/GameConfig.swift`. Any reward amount set in AdMob is ignored.

How often interstitials appear is set in `Sources/Core/AdPacing.swift`: only after pressing **Replay**, at most after every second run, with at least 3 minutes in between. A rewarded video counts too. Remove Ads turns interstitials off completely and leaves the videos a player chooses.

The game asks for ads only through `AdService`. `AdMobProvider` shows the AdMob ads, `MockAds` the Debug stand-ins.

The game never asks for tracking permission (ATT), so ads don't use the device's advertising identifier. Adding that later needs a usage text in `Info.plist`, new privacy answers and a new policy text.

### 3. Purchases

1. In App Store Connect, sign the **Paid Apps** agreement and add your bank and tax details. All sales go to that account.
2. Under your app, open **In-App Purchases** and create five **Consumable** products:

| Pack | Placeholder product ID | Gems | Suggested price |
| --- | --- | --- | --- |
| Handful | `com.example.harvestkeep.gems.handful` | 80 | $0.99 |
| Pouch | `com.example.harvestkeep.gems.pouch` | 450 | $4.99 |
| Chest | `com.example.harvestkeep.gems.chest` | 1,000 | $9.99 |
| Vault | `com.example.harvestkeep.gems.vault` | 1,650 | $14.99 |
| Treasury | `com.example.harvestkeep.gems.treasury` | 3,600 | $29.99 |

3. Create four **Non-Consumable** products:

| Item | Placeholder product ID | Gives | Suggested price |
| --- | --- | --- | --- |
| Remove ads | `com.example.harvestkeep.removeads` | `removeAds` | $3.99 |
| Festival farmer | `com.example.harvestkeep.skin.farmer` | `farmerSkin` | $1.99 |
| Frost castle | `com.example.harvestkeep.skin.castle` | `castleSkin` | $1.99 |
| Skin bundle | `com.example.harvestkeep.skin.bundle` | `farmerSkin`, `castleSkin` | $2.99 |

4. Use your own product IDs, such as `com.yourname.harvestkeep.gems.handful`, and put the same IDs in `Config/Info.plist` under `HarvestKeepMonetization > GemPacks` and `> Unlocks`.
5. Put them in `Config/HarvestKeep.storekit` too, so testing in Xcode keeps working.
6. Test with a **Sandbox** Apple Account on a real iPhone before release. For that, set **Product > Scheme > Edit Scheme > Run > Options > StoreKit Configuration** to **None**.

Prices are set only in App Store Connect. The shop shows them in the player's currency and works out the bonus percentages by itself.

### 4. Before you submit

- Replace the `[YOUR ...]` placeholders in `Resources/PrivacyPolicy.html` and read it through. Host the same file at a public address, then put that address into App Store Connect and into `PrivacyPolicyURL` in `Config/Info.plist`. While that value is empty, the game shows the copy inside the app.
- Fill in **App Privacy** in App Store Connect. AdMob collects data, so follow [Google's list](https://developers.google.com/admob/ios/privacy/data-disclosure). `Resources/PrivacyInfo.xcprivacy` covers the game's own code.
- Add a support address, screenshots, the age rating answers and, for the EU, your trader status.
- Submit the in-app purchases together with the first app version that uses them. Mention in the review notes where Restore purchases is and that ads are rare.
- Build once in Release and read the warnings. `Config/release-check.sh` lists every test ad ID and placeholder that is still there.
- Play it on a real iPhone: touch, sound, vibration, reminders, purchases in the sandbox, and flight mode.

Gems are saved on the device only. Deleting the app deletes them, and Apple can't restore consumable purchases. Remove Ads and skins are different: the game checks for them at every start, and **Restore purchases** does it on request.

## Project layout

| Path | Contents |
| --- | --- |
| `Sources/App` | App entry, view hosting, `GameScene` (run lifecycle, touch, events) |
| `Config` | `Info.plist` (AdMob and product IDs, privacy policy address), `HarvestKeep.storekit` (fake shop for Xcode) and `release-check.sh` (placeholder warnings) |
| `Sources/Config` | `GameConfig` (all gameplay numbers and gem prices), `Theme` (colors, font), `MonetizationConfig` (reads `Info.plist`) |
| `Sources/Core` | Game rules, saved profile, daily gift, reminder plan, ad pacing and sound synthesis, with no SpriteKit dependency |
| `Sources/Services` | Sound player, privacy consent, `AdService` with AdMob and mock ads, reminders, and the StoreKit 2 store |
| `Sources/Rendering` | Isometric projection, procedural art, characters, layered background, reuse of sprites, particles, haptics |
| `Sources/Input` | Virtual joystick |
| `Sources/UI` | HUD, purchase and skill buttons, and all cards, including the shop |
| `Sources/Localization` | Typed access to every player-facing string |
| `Resources` | `Localizable.xcstrings`, the app icon, the privacy manifest and the privacy policy |

## Make a new game from it

1. Balance: edit `Sources/Config/GameConfig.swift`. Field and stack growth (`FieldConfig.stages`), unit and enemy stats, costs, skills, last stand offers, the welcome and daily gifts, reminders (`ReminderConfig`), roads (`LaneConfig`), the village, archer towers (`TowerConfig`), bosses, weather, soldier control (`ControlConfig`) and `DifficultyConfig` are all there.
2. Colors: edit `Sources/Config/Theme.swift`.
3. Shapes: replace function bodies in `SpriteFactory.swift` (props), `CastleArt.swift` (castle levels) and `CharacterLook.swift` (characters). `SkinTier.swift` holds the colors and extras of each 10-wave look.
4. Sounds: change the recipes in `Sources/Core/SoundSynth.swift`. There are no audio files.
5. Words: edit `Resources/Localizable.xcstrings` in Xcode.
6. Icon: replace `AppIcon.png` in `Resources/Assets.xcassets`, 1024 x 1024 pixels without transparency.
7. Name: change **Display Name** and **Bundle Identifier** in the target settings.

Add new Swift files from inside Xcode so they join the target.

## Languages

iOS picks the language from the device settings. Included: English (fallback), Turkish, German, Spanish, French, Brazilian Portuguese and Japanese. To add one, open `Localizable.xcstrings` and press **+**.

To test one, choose **Product > Scheme > Edit Scheme > Run > Options > App Language**.

## Automated build

`.github/workflows/ios-screenshots.yml` checks the game rules, builds the app and takes simulator screenshots on GitHub's Macs after every push. `DemoPilot.swift` plays the game for it and is left out of Release builds.

## Optional: XcodeGen

`project.yml` is optional. Ignore it unless you already use XcodeGen and want to regenerate the project.
