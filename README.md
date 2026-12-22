<table>
  <tr>
    <td width="132" valign="middle">
      <img src="docs/assets/Soon-icon-hero.png" alt="Soon icon" width="112">
    </td>
    <td valign="middle">
      <h1>Soon</h1>
      <p>See your next Apple Calendar event in the Mac menu bar. Check today and tomorrow at a glance, or join a call when the one-minute reminder appears.</p>
    </td>
  </tr>
</table>

[Download Soon for macOS](https://github.com/effective-dev-opensource/Soon/releases/latest/download/Soon.dmg) · [Release notes](RELEASE_NOTES.md)

## Your day in the menu bar

Soon shows how long you have until your next meeting. Once it starts, the countdown shows how much time is left. Open the menu to see meeting rooms, video links and all-day events.

<p align="center">
  <img src="docs/demo/marketing-schedule.png" width="100%" alt="Soon menu with Marketing Sync in Moon, a Zoom link and tomorrow’s schedule">
</p>

## One-minute reminders

A minute before a timed event, Soon shows a reminder at the top of your screen. Click anywhere outside the buttons to keep working in the app underneath.

<p>
  <img src="docs/demo/marketing-sync-moon.gif" width="100%" alt="Marketing Sync in Moon with Join Zoom and Cancel">
</p>

<p>
  <img src="docs/demo/coffee-with-kate-skuratov.gif" width="100%" alt="Coffee with Kate at Skuratov Agrarka with an Okay button">
</p>

**Join** opens the meeting link. **Cancel** dismisses the reminder. If the event has no video link, choose **Okay**. Dismissing a reminder never changes the calendar event.

Turn reminders on or off in **Settings → One-minute reminders**. Your choice is saved, and the menu bar countdown works either way.

## Requirements

- macOS 26 or newer
- Apple silicon or Intel

## Install

Download `Soon.dmg` from the latest GitHub Release, open it, and drag `Soon.app` into Applications. On first launch, allow Calendar access.

## Run Locally

Use Xcode 26 or newer with the Swift toolchain.

```bash
./script/build_and_run.sh
```

## Preview the reminder

Run `swift run Soon --demo-reminder` to show a sample meeting without accessing your calendar. Add `--no-link` to preview a meeting without a conference link. Any button closes the demo without opening a link. The demo exits automatically when the sample meeting starts.

## Build A DMG

```bash
./script/package_dmg.sh
```

This creates `dist/Soon-1.6.dmg` and `dist/Soon.dmg`.

## Repository Layout

- `Sources/CalendarMenu/` Swift app source
- `Assets/Soon.icon/` adaptive Icon Composer source icon
- `docs/assets/` public brand assets used in the README
- `docs/demo/` public screenshot media used in the README
- `script/` local build and packaging scripts

## Privacy

Soon reads events from Apple Calendar using the system EventKit permission prompt. It does not require an account, server, or cloud sync of its own.

## License

Soon is available under the MIT License. See `LICENSE`.

## Stars

[![Star History Chart](https://api.star-history.com/svg?repos=effective-dev-opensource%2FSoon&type=Date)](https://star-history.com/#effective-dev-opensource/Soon&Date)
