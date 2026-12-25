# Installing iKona

iKona needs an Apple silicon Mac running macOS 27.2 or later.

iKona is signed by its developer but not notarized by Apple. macOS blocks such apps when they are
downloaded, including the small helper iKona uses to read what is playing, so each version needs one
Terminal command before its first launch. Your settings and permissions carry over between versions.

## Install

1. Open `iKona-<version>.dmg`.
2. Drag **iKona** onto the **Applications** folder.
3. Eject the disk image.

## First launch

1. Open **Terminal** (Applications → Utilities → Terminal).
2. Paste these two lines and press Return. They remove the download mark from iKona and open it:

       xattr -dr com.apple.quarantine /Applications/iKona.app
       open /Applications/iKona.app

iKona has no Dock icon. It lives in the menu bar (the leaf icon) and in the island at the top of
the screen.

If you opened iKona first and macOS said it was "Not Opened", click **Done** and run the command.
This guide uses the command, not **Open Anyway** in System Settings, because the command is the
tested way to unblock both iKona and the helper that reads what is playing.

## Permissions

iKona asks for each permission when it first needs it:

| Permission             | Asked when                                                        | Used for                             |
| ---------------------- | ----------------------------------------------------------------- | ------------------------------------ |
| Accessibility          | You allow it in Settings → Music                                  | Media keys in the island             |
| System Audio Recording | Music plays with Settings → Music → Bars move with the music on | A waveform that moves with the sound |
| Automation             | You first press Shuffle for Music or Spotify                      | Reading and changing shuffle         |
| Calendars              | You press Allow in the calendar or in Settings → Calendar         | Showing your events, read only       |

You can review them any time in System Settings → Privacy & Security.

## Update

1. Quit iKona from its menu bar icon.
2. Open the new DMG and drag iKona onto Applications, choosing **Replace**.
3. Run the two Terminal lines from [First launch](#first-launch) again. Your settings and
   permissions stay.

If macOS asks for Accessibility again after an update, switch iKona off and on in
System Settings → Privacy & Security → Accessibility.

## Uninstall

1. Quit iKona and, if it is on, turn off Open iKona when you turn on your Mac in its Settings.
2. Move `/Applications/iKona.app` to the Trash.
3. Optionally remove its settings: `defaults delete dev.ngockhanh.iKona`
4. Optionally remove it from the Accessibility list in System Settings → Privacy & Security.

## Check the download

Each DMG is published with a `.sha256` file. To check that your copy is intact:

    shasum -a 256 -c iKona-<version>.dmg.sha256
