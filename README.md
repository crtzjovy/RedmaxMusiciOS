# Redmax for iPhone (offline)

Native SwiftUI port of the Redmax desktop player. Works fully offline:
- Welcome screen after sign-in: greeting, library tiles, 7-day time-in-Redmax chart, account card, 8-second loading bar with waveform and 4 steps (tap to skip).
- Sign in / create account (salted PBKDF2, 3 wrong tries locks for 5 s). First start creates `admin` / `admin123` - change by making your own account.
- Automatically imports songs from the iPhone Music library on sign-in, when the app is opened, and whenever the library changes. Songs removed from the phone are removed from Redmax.
- Library: All songs, Favorites, Most played, Recently added, Artists, Playlists, live search.
- Player with shuffle / repeat / seek, lock-screen and headphone controls, background playback.

## Build the IPA with GitHub (no Mac needed)
1. Create a new GitHub repository and upload everything in this folder (keep the `.github` folder).
2. Open the **Actions** tab -> **Build IPA** -> wait for the green tick (about 5 minutes).
3. Open the finished run and download the **Redmax-ipa** artifact; unzip it to get `Redmax.ipa`.

## Install on your iPhone
The IPA is unsigned. Sign and install it with your Apple ID using **Sideloadly** (Windows/Mac) or **AltStore**.
- Free Apple ID: the app works for 7 days, then re-install.
- Paid Apple Developer account ($99/year): use TestFlight, 1 year validity.

## Important limits of iOS
- Only songs that are actually stored on the phone and not copy-protected can be imported. Apple Music downloads (DRM) and cloud-only songs are skipped and counted in the status line. Songs synced from a computer, bought from iTunes, or ripped files work.
- Not ported yet: online lyrics, artist pictures, trending, free-music downloads, microphone "Listen & identify", WhatsApp share.
