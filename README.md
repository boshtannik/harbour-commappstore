<p align="center">
  <img src="icons/172x172/harbour-commappstore.png" width="128" alt="Community Apps icon">
</p>

<h1 align="center">Community Apps for Sailfish OS</h1>

<p align="center"><strong>The community app catalog, right on your phone.</strong></p>

**Community Apps** lets you discover apps published outside the Jolla Store — browse what the Sailfish OS community has made, read about each app, and open it in Harpoon to install. Everything happens in a native Sailfish OS app.

## What you can do

- **Browse what's new and popular.** See fresh releases, popular apps and featured picks on the home page.
- **Explore by category.** Jump from a category to all apps in it, or search across several categories at once.
- **Search everything.** Find apps by name, developer, category or words from the description.
- **See the full picture.** Open an app card for its description, screenshots, rating, comments, and links to releases and the source repository.
- **Swipe through something random.** Use Random explore to flip through a shuffled stack of the whole catalog.
- **Install with Harpoon.** The install button opens Harpoon with the repository already filled in. Nothing is installed silently.
- **Share apps.** Send a link to an app to a friend.
- **Use it in your language.** English, Russian, French, Italian, German, Ukrainian and Finnish are supported; the interface follows the system language.

## Why it's convenient

- Native Sailfish OS look and feel — no browser, no accounts, no telemetry.
- The catalog stays out of the way: it loads over the network and is not stored offline.
- Everything is in one place: browse, search, read, share and install.

## Compatibility

Built for **aarch64** devices running **Sailfish OS 5.x**.

## Installation

1. Download the latest `harbour-commappstore-<version>.aarch64.rpm` from
   [Releases](https://github.com/boshtannik/harbour-commappstore/releases).
2. Install it on the phone — for example, open the file in a file manager, or run:

   ```sh
   devel-su pkcon install-local harbour-commappstore-*.aarch64.rpm
   ```

3. To install apps from the catalog, install **Harpoon** as well. Community Apps
   only opens Harpoon; it does not install packages by itself.

The catalog is the public [Harpoon Store](https://harpoon-store.manisak.com/).

## Links

- [Harpoon Store](https://harpoon-store.manisak.com/app/165)
- [Releases](https://github.com/boshtannik/harbour-commappstore/releases)
- [Report an issue](https://github.com/boshtannik/harbour-commappstore/issues)

Technical notes and build scripts live in the repository; this README is for
people who just want to use the app.

## License

MIT. See [LICENSE](LICENSE).

> Independent client for the public Harpoon Store catalog. Not affiliated with
> Jolla Ltd. or the Harpoon Store.
