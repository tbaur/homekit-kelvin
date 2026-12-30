# Security Policy

## Supported versions

Only the latest release gets fixes.

## Reporting a vulnerability

Please don't open a public issue. Go to the **Security** tab on GitHub and press **Report a vulnerability**, which only the maintainer can see. Say what you found, how to reproduce it, and what someone could do with it.

You should hear back within a week.

## What the app can do

The app asks for one permission, HomeKit. You can take it back at any time in **System Settings > Privacy & Security > HomeKit**. HomeKit gives an app access to your whole home, so this is everything the app does with it:

- It reads the names of your homes, rooms, accessories, and scenes. It needs them to list your lights, and to check that a scene name isn't taken.
- It reads the power, brightness, color temperature, hue, and saturation of the light you choose.
- It changes a light only when you press **Set the light now**. It sets the color temperature, and the brightness if you changed it. It also turns the light on, unless you switched that off.
- It adds a scene only when you press **Save the scene**. It never changes a scene you already have. The only scene it ever deletes is one that it just created and couldn't finish.
- It doesn't use your cameras, locks, sensors, automations, or anything else.

## What the app keeps

The app remembers which light you chose last, as an ID that means nothing outside this app. That's all it stores. It has no network code, no analytics, and no third-party dependencies, and it doesn't write logs. HomeKit itself talks to your lights and to iCloud, just as it does for the Home app.

## Your signing settings

Your developer team ID and app ID are in `Config/Local.xcconfig`. Git ignores that file, and `make lint` fails if your team ID ends up in the Xcode project. Please leave both out of issues and pull requests.
