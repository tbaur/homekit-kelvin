# homekit-kelvin

[![CI](https://github.com/tbaur/homekit-kelvin/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/tbaur/homekit-kelvin/actions/workflows/ci.yml?query=branch%3Amain)
[![CodeQL](https://github.com/tbaur/homekit-kelvin/actions/workflows/codeql.yml/badge.svg?branch=main)](https://github.com/tbaur/homekit-kelvin/actions/workflows/codeql.yml?query=branch%3Amain)
[![License](https://img.shields.io/badge/license-Apache%202.0-blue.svg)](LICENSE)
[![macOS](https://img.shields.io/badge/macOS-15%2B-black.svg?logo=apple)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/swift-6-orange.svg?logo=swift)](https://www.swift.org)

**Set your Apple Home lights to an exact color temperature, and save it as a scene.**

Apple's Home app gives you a color picker, but nowhere to type a number. That makes it hard to match two lamps, or to get back to the white you liked last week. Homekit Kelvin is a small Mac app where you type the number, in kelvin or in mired.

It works through HomeKit, so your lights stay paired with Apple Home. The scenes you save belong to your home, so the Home app, Siri, and your automations can use them even when this app isn't running.

<img src="docs/window.png" width="420" alt="The Homekit Kelvin window. At the top you choose a light and see what it's set to right now. Below that you type kelvin, mired, and brightness, then set the light or save a scene. A bar at the bottom shows the result.">

## Features

- **Type the exact number,** in kelvin or mired. The other one fills itself in, and you can see what the light will be set to before you press anything.
- **Set the brightness too,** or leave it alone.
- **Save it as a scene.** The scenes you already have are never changed.
- **Know that it worked.** After setting a light, the app asks the light what it's set to and shows you the answer.
- **See what a light is set to right now:** power, brightness, color temperature, hue, and saturation.
- **Keeps up with the Home app.** Add, rename, move, or remove a light there, and the list here updates by itself.
- **No account, no analytics, and no network code.** There are no third-party dependencies either.

## Quick Start

There's nothing to download. Outside the App Store and TestFlight, Apple only lets an iPad app run on devices that its developer has registered, so you build and sign your own copy. A free developer account is enough. Check the [requirements](#requirements) first.

### 1. Get the code

```bash
git clone https://github.com/tbaur/homekit-kelvin.git
cd homekit-kelvin
```

If you only want a look, run `make demo`. It opens the app with three made-up lights. You don't need a home or a developer account for it, and it can't touch your real lights.

### 2. Add your signing settings

```bash
cp Config/Local.xcconfig.example Config/Local.xcconfig
```

Open the new file and fill in your team ID and an app ID that nobody else uses. Git ignores this file, so you won't commit it by accident.

### 3. Install

If the app is already open, quit it first.

```bash
make install
```

This builds the app and puts it in `~/Applications`.

### 4. Open it

Open **Homekit Kelvin** from `~/Applications`. The first time, macOS says the app is for testing and won't open it. Press **OK**, go to **System Settings > Privacy & Security**, scroll down to **Security**, and press **Open Anyway**. When macOS asks whether the app can use your home, allow it.

To update later, run `git pull` and `make install` again. To remove the app, drag it to the Trash. Your scenes stay in your home.

## Using It

1. **Choose a light.** The app remembers it for next time. **Right now** shows what the light is set to. If something else changes the light, press **Refresh**.
2. **Type a number** under **Kelvin** or **Mired**.
3. **Change the brightness** if you want. It starts at the light's current level. If you clear it, the brightness stays out of it, and a scene leaves the light at whatever level it's on.
4. **Press Set the light now** to see how it looks.
5. **Press Save the scene** when you like it. The app suggests a name, such as "Desk Lamp 2800K". To replace an old scene, delete it in the Home app first.

Both buttons also turn the light on. There's a switch if you don't want that.

## Supported Devices

Any light in Apple Home that can change its color temperature. It doesn't matter who made it, or whether it uses a bridge. Lights that only dim, or that only have hue and saturation, won't show up in the list.

## Good to Know

- **The number can be off by a little.** HomeKit counts in whole mireds (1,000,000 ÷ kelvin), so it can't store every kelvin value. If you type 2800K, the light gets 357 mireds, which is 2801K.
- **With a free developer account, the app stops opening after 7 days.** That's Apple's limit. Run `make install` again to renew it. Your scenes keep working either way.
- **Setting a color temperature turns off Adaptive Lighting** for that light. You can turn it back on in the Home app.
- **It's really an iPad app.** Native Mac apps can't use HomeKit. Mac Catalyst apps can, but Apple only lets paid developer accounts sign them. An iPad app works with a free account, and Macs with Apple silicon can run it.
- **It should work on an iPhone or iPad too,** with iOS 18 or later, but that hasn't been tested. If you try it, [let me know](https://github.com/tbaur/homekit-kelvin/issues).

## Not Working?

1. **The app won't open any more.** If you have a free developer account, the 7 days are probably up. Run `make install` again.
2. **macOS blocks the app in the `.build` folder.** Open the one in `~/Applications` instead. macOS only opens an iPad app from a special wrapper, and `make install` adds it.
3. **The app says it needs access to your home.** Turn on Homekit Kelvin in **System Settings > Privacy & Security > HomeKit**, then open the app again.
4. **Your light isn't in the list.** It probably can't change its color temperature through HomeKit. See [Supported Devices](#supported-devices).
5. **The light ends up on a different number.** Some lights round to what they can show. Type the number the light reports, and your scene will match it.

If none of that helps, [open an issue](https://github.com/tbaur/homekit-kelvin/issues).

## Security

HomeKit gives an app access to your whole home. This one uses it to list your lights, to read and set the one you choose, and to add the scenes you save. It remembers which light you chose last and stores nothing else. [SECURITY.md](SECURITY.md) has the details, and tells you how to report a problem privately.

## Requirements

- A Mac with Apple silicon and macOS 15 or later, signed in to the Apple Account that your home uses
- Xcode 27 with the iOS platform installed, signed in to a developer account. A free one is enough. Xcode calls it a Personal Team.
- At least one [light that can change its color temperature](#supported-devices)

## More Info

- [Contributing](CONTRIBUTING.md): how the code is organized, and how to send a change
- [Releasing](RELEASING.md)
- [Security](SECURITY.md)
- [Code of Conduct](CODE_OF_CONDUCT.md)
- [Report Issues](https://github.com/tbaur/homekit-kelvin/issues)
- [Changelog](CHANGELOG.md)

## Trademarks

Homekit Kelvin is an independent project. It is not affiliated with or endorsed by Apple. Apple, HomeKit, iPad, iPhone, Mac, macOS, Siri, and Xcode are trademarks of Apple Inc.

## License

Copyright 2026 tbaur

Licensed under the Apache License, Version 2.0. See [LICENSE](LICENSE) file for details.
