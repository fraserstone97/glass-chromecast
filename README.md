# Glass Home and Glassfin for your Chromecast

This turns a **Chromecast with Google TV (4K)** into something much closer to an Apple TV:

- **Glass Home**: a new home screen, with your apps in a glass dock and what's good on your services.
- **Glassfin**: films and series from your friend's Jellyfin server.
- **Glass Aerials**: Apple's slow aerial films as the screen saver.
- **AirPlay**, if you want it, through a free app.

Nothing is deleted from your Chromecast, and one command puts Google's home screen back.

## What you need

- A computer with **Claude Code**, on the **same Wi-Fi** as the Chromecast. Switch off any VPN.
- Your **Chromecast remote**.
- The **message your friend sent you**, and your **username and password** for their server.
- About half an hour.

## What to do

**Paste your friend's message into Claude Code.** That's it. Claude does the work and tells you what
to press, one step at a time.

No message? Paste this:

> Set up my Chromecast from https://github.com/fraserstone97/glass-chromecast. Follow its CLAUDE.md and take me through it one step at a time.

## The bits you'll do yourself

Claude will ask for each of these when it's time.

**1. Turn on developer options**

1. On the Chromecast, open **Settings** (your picture or the gear, top right).
2. Go to **System › About**.
3. Scroll down to **Android TV OS build** and press the middle button **seven times**.
   It says "You are now a developer".

**2. Turn on wireless debugging**

1. Press Back once, to **System**, then open **Developer options** near the bottom.
2. Turn on **USB debugging**.
3. Open **Wireless debugging**, turn it on, and allow it on your network.

**3. Pair the computer**

1. On that same Wireless debugging page, choose **Pair device with pairing code**.
2. Tell Claude the **six-digit code** and the **IP address and port** in that box. Leave it open until Claude says so.
3. Then press Back and tell Claude the **IP address and port** on the page itself. The port is different.

**4. Sign in** to Glassfin with your username and password, or with a Quick Connect code.

**5. Install the AirPlay app** from the Play Store, if you want it.

## About AirPlay

Some TVs have Apple's own AirPlay built in. A Chromecast doesn't, and Apple's version can't be added.
**AirScreen**, from the Play Store, does much of the same job: your iPhone, iPad or Mac sees the
Chromecast in its AirPlay list, for photos, music, your own videos and showing your screen. It's free
with ads, with a paid version.

Netflix, Disney+, Apple TV+ and the like block apps like this, so use their own apps on the Chromecast.

## If something goes wrong

- **It can't connect.** Same Wi-Fi? VPN off? On a Mac, allow the "find devices on your local network"
  question, or switch your terminal on in System Settings › Privacy & Security › Local Network.
- **It lost the Chromecast.** Wireless debugging switches itself off when the Chromecast restarts.
  Turn it on again and give Claude the new port.
- **You want it back as it was.** Tell Claude: "undo the Chromecast setup".

When you're finished, turn **Wireless debugging** and **USB debugging** off. Everything keeps working.

## Licences

Glass Home and Glass Aerials: [Apache 2.0](https://github.com/fraserstone97/glass-home). Glassfin: GPL 2.0,
a fork of [Wholphin](https://github.com/damontecres/Wholphin); the source of this exact version is in
[`source/`](source).
