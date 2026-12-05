# Trail Beacon

A phone-to-phone Bluetooth beacon to help find lost or injured hikers on Newfoundland trails, where there is often no cell service.

- **Beacon mode** – the hiker's phone quietly broadcasts a low-power Bluetooth signal.
- **Search mode** – a searcher's phone shows WARMER / COLDER and vibrates faster as they get closer, like an avalanche beacon.

> Prototype. Not a replacement for a satellite messenger, a personal locator beacon, or telling someone your route.

## Install on Android (no computer needed)

1. On your Android phone, open this repository's **Releases** page.
2. Open the newest **Trail Beacon test build**.
3. Tap **app-release.apk** to download, then open it to install.
   - If asked, allow your browser to "Install unknown apps".
4. Install it on two phones: one hiker, one searcher.

Every push to `main` builds a new version automatically (see the **Actions** tab).

## Field test

| Test | Open field | In the woods | Phone on ground behind a log |
|---|---|---|---|
| Distance first detected | ___ m | ___ m | ___ m |
| WARMER/COLDER led you to it? | Y / N | Y / N | Y / N |
| Beacon battery drop over 8 hrs | ___ % | | |

## iPhone

Planned. Requires a cloud Mac build (e.g. Codemagic) and an Apple Developer account. Known limit to test: iPhones broadcast in an Apple-only format when the app is in the background.

## Building locally

See [SETUP.md](SETUP.md).
