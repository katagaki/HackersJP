# HackersJP

![Banner image depicting the Hackers app showing lists of stories and comments.](github/banner.png?raw=true "Hackers")

A Hacker News app for Japanese readers.

**Download: [App Store](https://apps.apple.com/app/id6463075798)**

## Development

### What works
- Viewing top 30 stories
- Viewing Jobs and Show HN articles
- Support for other HN sorts
- Support for viewing comments
- Opening story URLs
- Sharing story and HN URLs
- Searching stories (via the HN Search API by Algolia)
- On-device translation of titles and comments to Japanese using Apple Translation

## Building

Open `Hackers.xcodeproj` in Xcode and build. Swift Package Manager dependencies are resolved automatically.

Networking lives in the local `HNKit` package, which wraps the Hacker News Firebase API and the Algolia HN Search API. Run its tests with `swift test` in `HNKit/`.
