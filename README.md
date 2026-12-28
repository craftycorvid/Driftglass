<picture>
  <source media="(prefers-color-scheme: dark)" srcset="README.assets/Icon-DarkMode.png">
  <img src="README.assets/Icon.png" alt="Icon" width="128">
</picture>

# Driftglass

Tidal Music Streaming Client for macOS with a Liquid Glass UI, written in Swift

Driftglass is a fork of [TidalSwift](https://github.com/melgu/TidalSwift) by [Melvin Gundlach](https://github.com/melgu), started in December 2026 from version 1.3.3. It keeps the original's features and redesigns the interface with Liquid Glass: a floating player bar, a native sidebar and toolbar, and a side panel for the queue and lyrics. Liquid Glass needs macOS 26 or later, macOS 14 and 15 get a translucent look instead.

It supports all major features of the official Tidal app, including Hi-Res and Dolby Atmos, while adding additional ones, like New Releases, automatic Dark Mode, Downloads & Offline Playback – all while being only 1/10th the size of the official app.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="README.assets/LiquidGlass-DarkMode.png">
  <img src="README.assets/LiquidGlass.png" alt="Albums in the collection with the queue open">
</picture>

The app is built on [TidalSwiftLib](https://github.com/melgu/TidalSwiftLib), Melvin's Swift library for the Tidal API. For now, it uses [a fork](https://github.com/craftycorvid/TidalSwiftLib) with a few additions for the home, artist and album pages and for reporting plays.

Melvin also makes [TidalSwiftCLI](https://github.com/melgu/TidalSwiftCLI), a `tidal` command line tool and MCP server for macOS and Linux.



## Download

The easiest way is [Homebrew](https://brew.sh):

```sh
brew install --cask craftycorvid/tap/driftglass
```

Or download the latest version [here](https://github.com/craftycorvid/Driftglass/releases).
After downloading and unpacking the Driftglass.zip, move the app to the Applications folder.

The app is notarized by Apple, so macOS only asks for confirmation the first time you open it.

Driftglass and TidalSwift can be installed side by side. Each has its own login, settings and offline library.

### Build it yourself

You need a current version of Xcode, and [Git LFS](https://git-lfs.com) for the icons and images.

```sh
git lfs install
git clone https://github.com/craftycorvid/Driftglass.git
open Driftglass/Driftglass.xcodeproj
```

In Xcode, choose your own team under Signing & Capabilities, then run the `Driftglass` scheme.



## Impressions

The artists, albums and covers in these screenshots are made up.

### Home

Tidal's own home page with your shortcuts, mixes and recommendations, as well as Staff Picks and Uploads.

![Home](README.assets/Home.png)

What you play in Driftglass for at least 30 seconds is reported to Tidal, like in the official apps. It shows up in Recently played on all your devices and counts for your recommendations, also when you listened offline. If you don't want that, turn off Account › Report Plays to Tidal.

### New Releases

Unlike the official Tidal app, Driftglass can display new releases by your favorite artists.

![New Releases](README.assets/NewReleases.png)

### Offline

This is a big one. The official desktop app still doesn't support offline playback – and probably never will. This app does! The Offline section shows up in the sidebar as soon as you save something.

![Offline Tracks](README.assets/OfflineTracks.png)

### Downloads

It even goes a step further. You can download music to your hard drive and do with it whatever you want.

![My Downloads](README.assets/Downloads.png)

### My Mixes

![My Mixes](README.assets/MyMixes.png)

### Search

![Search](README.assets/Search.png)

### Collection

Everything you add to your collection in Tidal is here, too, sorted the way you like.

![Playlists](README.assets/Playlists.png)

![Albums](README.assets/Albums.png)

![Tracks](README.assets/Tracks.png)

![Videos](README.assets/Videos.png)

![Artists](README.assets/Artists.png)

### Detail Views

The names of artists and albums are links, and album pages show the audio quality. Other versions of an album, like the one in Dolby Atmos or a deluxe edition, are listed below its tracks, followed by more albums by the artist, related albums and related artists.

![Album View](README.assets/AlbumView.png)

Point at a track and click the play button, or double-click the row. Below the top tracks, an artist's albums, EPs and singles, live albums, compilations, playlists, videos and similar artists each have their own section.

![Artist View](README.assets/ArtistView.png)

### Login

![Login](README.assets/Login.png)

### Live Lyrics

![Lyrics](README.assets/Lyrics.png)

### Credits

Credits, artist bios and large covers open in a glass panel.

![Credits](README.assets/Credits.png)

### Dark Mode

Driftglass obviously supports the macOS Dark Mode.

![Artist View (Dark Mode)](README.assets/ArtistView-DarkMode.png)

### Touch Bar

![Touch Bar](README.assets/TouchBar.png)



## License

Driftglass is licensed under the [GNU General Public License v3.0](LICENSE), like TidalSwift.
