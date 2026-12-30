# Contributing to homekit-kelvin

Thanks for helping out. Please follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## Issues

Have a look at the [existing issues](https://github.com/tbaur/homekit-kelvin/issues) first. If yours isn't there, open one with the bug or feature template. If it's a security problem, please report it privately instead. [SECURITY.md](SECURITY.md) explains how.

**Everyone can read issues.** Before you paste text or a screenshot, swap the names of your home, rooms, and lights for made-up ones, such as `Zone One` or `Desk Lamp`.

## Development

You need a Mac with Xcode 27 and its iOS platform. For most changes you don't need a home, a light, or a developer account:

```bash
git clone https://github.com/tbaur/homekit-kelvin.git
cd homekit-kelvin
make check
make demo
```

| Target | What it does |
|---|---|
| `make check` | Runs `lint`, `test`, and `build`. Do this before every push. |
| `make lint` | Checks the Swift with `swift format`, and makes sure your team ID isn't in the project |
| `make format` | Formats the Swift |
| `make test` | Runs the unit tests, with warnings as errors |
| `make build` | Compiles the app for iOS without signing it, with warnings as errors |
| `make demo` | Opens the app with made-up lights |
| `make install` | Signs the app and puts it in `~/Applications` |
| `make open` | Opens the project in Xcode |
| `make clean` | Deletes everything that was built |

The app has no third-party dependencies, and I'd like to keep it that way.

## How the code is organized

| Path | What's in it |
|---|---|
| `Core/` | Everything that can be tested without Apple's frameworks: converting units, checking ranges, the linked fields, and `SceneModel`, which decides what to send to a light and in which order |
| `App/ContentView.swift` | The window |
| `App/HomeKitSource.swift` | The calls to HomeKit, and nothing else |
| `App/SampleHome.swift` | The made-up home for `make demo` and Xcode previews. It isn't in release builds. |
| `Tests/` | Unit tests for `Core/`, with a fake home and fake lights |
| `Config/` | Build settings and the HomeKit entitlement |

`SceneModel` never talks to HomeKit itself. It goes through the protocols in `Core/LightSource.swift`, so the tests and the demo can stand in for a real home. If your change makes a decision, put it in `Core/`, where a test can reach it. Keep `App/HomeKitSource.swift` as simple as you can.

`App/HomeKitSource.swift` has no automated tests, because it needs a real home. If you change it, run `make install`, set a light, and save a scene.

If you choose a team in Xcode's Signing & Capabilities pane, Xcode writes your team ID into the project file, and `make lint` fails. Put it in `Config/Local.xcconfig` instead. Git ignores that file.

## Pull requests

1. Branch from `main`, with a name like `fix/short-description`.
2. If you change how something behaves, add or update a test. For a bug fix, add a test that fails without your fix.
3. If people will notice the change, update the [README](README.md). If the window looks different, replace `docs/window.png` too, using the made-up lights from `make demo`.
4. Write the title as a [Conventional Commit](https://www.conventionalcommits.org), such as `fix: keep the typed number after an error`. Your pull request is squashed into one commit with that title, and the title decides the next version:

| Prefix | Release |
|---|---|
| `fix:`, `perf:` | patch |
| `feat:` | minor |
| `feat!:` or a `BREAKING CHANGE:` footer | major |
| `docs:`, `test:`, `refactor:`, `chore:`, `ci:`, `style:` | none |

Leave `CHANGELOG.md` and the version in `Config/App.xcconfig` alone. release-please updates them.

CI runs the lint and the unit tests on Linux, and builds the app on a Mac. Both have to pass before a merge.
