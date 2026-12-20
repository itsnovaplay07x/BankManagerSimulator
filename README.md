# Bank Manager Simulator

Offline, single-player Android simulator built with Godot 4.7.2 stable, GDScript and the Compatibility renderer. Phase 1 covers exploration in a fictional branch. All money is fictional.

[Latest signed Android APK](https://github.com/itsnovaplay07x/BankManagerSimulator/releases/latest/download/BankManagerSimulator.apk) · [Release history](https://github.com/itsnovaplay07x/BankManagerSimulator/releases) · [Build and signing](ANDROID.md)

![Main menu rendered on desktop](.media/menu.jpg)

## Play

Install the ARM64 debug APK on a compatible Android 7+ device with OpenGL ES 3.0. Allow installation from your chosen download app if prompted. Use the release APK for updates. Disposable CI artifacts carry different signatures when signing secrets are unavailable.

Choose **New Game** to start with ₹10,00,000. This replaces the previous game. Drag on the left to move, hold Run to sprint, and drag on the right to look. Tap View for first person. Center the dot on a door, reader or device and press Use. Aim down to inspect desks. Use the manager's desk in the far left cabin to finish the exploration objective. The entrance behind spawn leads to parking. Use the wall reader to close a sliding door.

![Gameplay rendered on desktop](.media/branch.jpg)

Pause with II or Android Back. Continue restores a valid save. Autosave runs every 25 seconds, on pause, on backgrounding and when returning to the menu. Local JSON files in Godot's user directory use version 1. Removing app data or uninstalling deletes saves.

## Development

Import project.godot in Godot 4.7.2. Desktop controls use WASD or arrows, Shift, right mouse drag, E, C and Escape. For automated testing run the following from the checkout.

```sh
godot --headless --import
godot --headless --path . -- --regression
```

The regression scene exercises menu navigation, movement, animation state, simulated multitouch, pause, door collision and interaction, settings and save restoration using an isolated user directory. See [Android build instructions](ANDROID.md) for SDK setup and signature verification. A physical device pass is still needed for gestures, lifecycle, frame rate, thermal behavior and memory.

## Extending the game

- main.gd coordinates game state, objectives and graphics. storage.gd validates settings and saves.
- branch.gd batches modular surfaces and furniture. branch/door.gd manages sliding doors, readers and occupancy checks.
- player.gd, follow_camera.gd and character.gd separate motion, camera and the reusable rig.
- interaction.gd reads prompt and detail metadata or calls toggle on a targeted body. Future account, loan, transaction and security screens can subscribe to explicit device actions here.
- ui/screen.gd owns navigation and finger tracking. audio.gd mixes the bundled music and effects.
- NPCs, customer queues, employees, banking operations, dynamic economy and expansion are outside this version. They can reuse the avatar, branch layout and versioned persistence.

See [asset credits](ASSETS.md).
