# Harvest Keep

An offline, portrait, endless arcade game for iOS 17+. Harvest wheat, stack it on your back, sell it at the machine, and spend the coins on defenders and castle upgrades while enemy waves get harder and then stay at peak difficulty.

Swift + SpriteKit. No third-party code, network, accounts, ads, analytics, save files, or art and audio assets.

## Run it (Xcode only, no XcodeGen)

You need a Mac with Xcode 16 or newer.

1. Clone the repository:
   ```
   git clone <repository-url>
   ```
2. Double-click `HarvestKeep.xcodeproj` in the cloned folder.
3. At the top of the Xcode window, choose the **HarvestKeep** scheme and any iPhone simulator.
4. Press **Cmd + R**.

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
- The stack holds 20 bundles, then shows **MAX**.
- Stand in the dashed square to turn bundles into coins.
- The bottom row buys Militia, Archers, Guardians, castle repairs and castle upgrades.
- When the castle falls, tap once to replay. Everything resets. The best score lasts until the app is closed.

## Project layout

| Path | Contents |
| --- | --- |
| `Sources/App` | App entry, view hosting, `GameScene` (run lifecycle, touch, events) |
| `Sources/Config` | `GameConfig` (all gameplay numbers) and `Theme` (colors, font) |
| `Sources/Core` | Game rules with no SpriteKit dependency |
| `Sources/Rendering` | Isometric projection, procedural art, characters, particles, haptics |
| `Sources/Input` | Virtual joystick |
| `Sources/UI` | HUD, purchase buttons, pause and game over cards |
| `Sources/Localization` | Typed access to every player-facing string |
| `Resources` | `Localizable.xcstrings` |

## Make a new game from it

1. Balance: edit `Sources/Config/GameConfig.swift`. The hero's `carryCap`, unit and enemy stats, costs, and `DifficultyConfig` (`secondsToPeak` and the `peak...` values) are all there.
2. Colors: edit `Sources/Config/Theme.swift`.
3. Shapes: replace function bodies in `SpriteFactory.swift` (props) and `CharacterLook.swift` (characters).
4. Words: edit `Resources/Localizable.xcstrings` in Xcode.
5. Name: change **Display Name** and **Bundle Identifier** in the target settings.

Add new Swift files from inside Xcode so they join the target.

## Languages

iOS picks the language from the device settings. Included: English (fallback), Turkish, German, Spanish, French, Brazilian Portuguese and Japanese. To add one, open `Localizable.xcstrings` and press **+**.

To test one, choose **Product > Scheme > Edit Scheme > Run > Options > App Language**.

## Optional: XcodeGen

`project.yml` is optional. Ignore it unless you already use XcodeGen and want to regenerate the project.
