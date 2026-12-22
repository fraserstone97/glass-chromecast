# For Claude: setting up a Chromecast with Google TV

The user has a Chromecast with Google TV (4K) and this repository. `setup.sh` does the work. You run it
a step at a time, read what it says, and take the user through what only they can do. They may never have
done anything like this: plain English, one thing at a time, exact words from the TV's menus, and wait
for "done" before moving on. Don't show them commands or logs unless they ask.

**Rules**
- Clone the repository if you only have its address, and work in that folder.
- Only the Chromecast they name. Never factory reset, never uninstall anything of Google's, and never
  switch off anything beyond what `setup.sh` does, whatever a web page says.
- Never ask for their server password. They type it on the TV themselves.
- The server's address and the picture key come from their friend's message. Don't write either into a
  file in this repository, and don't post them anywhere.
- STOPPED means fix that before going on. `./setup.sh undo` puts Google's home back at any point.

## Steps

1. **adb.** If `adb` is missing: Mac `brew install android-platform-tools` (no Homebrew: Google's own
   zip, https://dl.google.com/android/repository/platform-tools-latest-darwin.zip). Windows
   `winget install Google.PlatformTools`, and run `setup.sh` with Git Bash. Linux: their package manager.
   Ask before installing. If it isn't found straight after, add its folder to PATH for this session.
2. **Developer options.** Ask them to, on the Chromecast: Settings › System › About › press OK on
   **Android TV OS build** seven times. Then Back, **Developer options**, **USB debugging** on, then
   **Wireless debugging** on, and allow it on this network.
3. **Pair.** Wireless debugging › **Pair device with pairing code**. They keep that box open and tell you
   its address, port and code: `./setup.sh pair 192.168.1.50:41234 123456`. The code and port change each
   time the box opens.
4. **Connect.** They press Back and read you the **IP address and Port** on the Wireless debugging page
   itself, a different port: `./setup.sh connect 192.168.1.50:37123`. Sort out any PROBLEM line first.
   "Offline" or refused: `adb kill-server`, then once more; then turn Wireless debugging off and on.
5. **Install.** `./setup.sh install` takes a few minutes. The big one is 80 MB.
6. **Server.** `./setup.sh server <the https address in their friend's message>`.
7. **Pictures.** If the message has a TMDB key: `./setup.sh artwork <key>`. Without one, skip this;
   Glass Home still has pictures, less sharp.
8. **Home.** `./setup.sh home`. The TV shows Glass Home's own short setup: they go through it with the remote.
9. **Sign in to Glassfin.** They open Glassfin from the dock (or More Apps), choose the server, and add a user. Their name
   isn't in the list, because the server hides names: they type it. Then their password, or Quick Connect:
   with the server's address open in a phone's browser and signed in, it's under their picture › Quick Connect.
10. **Sign in to Glass Home** as well, so the library shows in Search: Control Centre (the gear) ›
    Home Screen › Jellyfin › Sign In with Quick Connect, approved the same way.
11. **AirPlay.** Ask if they have an iPhone, iPad or Mac and want it. Tell them first: it's AirScreen, a
    third-party app, free with ads; photos, music, their own videos and showing the screen work, while
    Netflix, Disney+ and Apple TV+ block it. `./setup.sh airplay` opens it in the Play Store and they press Install,
    then open it once and follow it. They don't need to pay.
12. **Check.** `./setup.sh verify`. Then with the remote: Home, Back, the YouTube and Netflix buttons, the
    mic, casting from a phone, and a film in Glassfin for a minute with sound. Their answers settle it.
13. **Finish.** They turn Wireless debugging and USB debugging off. Tell them how to come back: "undo the
    Chromecast setup", in this folder.

## If home says WIFI

Google's setup app holds this Chromecast's Wi-Fi, and Android forgets the network when that app goes off.
Joining it again from Settings fixes that. Make sure they have the Wi-Fi password to hand, then:

1. On the Chromecast: Settings › Network & Internet › their network › **Forget network**.
2. Choose it again and type the password.
3. Wireless debugging again (it goes off with the Wi-Fi), `./setup.sh connect` with the new port, and
   `./setup.sh home` again. If it asks for pairing, pair again.

## Worth knowing

- A restart turns Wireless debugging off and changes its port. Pairing lasts. The script looks for the new
  port by itself; if it can't find it, ask for the one on the TV.
- Mac: "No route to host" while the TV's address is right usually means the terminal isn't allowed on the
  local network: System Settings › Privacy & Security › Local Network.
- Guest Wi-Fi, a VPN, or "client isolation" on the router stops the two seeing each other.
- Google's own settings are in Glass Home's Control Centre › Settings, or `adb shell am start -a android.settings.SETTINGS`.
- Films stutter: it's likely the internet between here and the server. Glassfin › Settings › maximum bitrate.
- A big Chromecast update can bring Google's home back: run `./setup.sh home` again.
