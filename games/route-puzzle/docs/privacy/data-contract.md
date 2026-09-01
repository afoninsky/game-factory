# Route Forge data, observability, and permission contract

## Production v1 decision

Route Forge is an offline, account-free game. It has no analytics, advertising,
billing, crash-reporting, remote-configuration, social, or network SDK. It does
not transmit app-originated events or personal data. Gameplay must remain
complete without a connection.

The app keeps only the following state in Flutter's local restoration data:

- save-schema version;
- current generated puzzle and placements;
- tutorial completion;
- sound and haptics settings;
- selected difficulty;
- local solved-puzzle count;
- fastest local solve time for each difficulty; and
- elapsed time for the current puzzle.

The state contains no name, account, contact detail, advertising identifier,
location, device identifier, free-form text, or cross-app data. Android removes
it when the user clears app data or uninstalls the game. Corrupt or unsupported
state falls back to a fresh tutorial instead of being uploaded or repaired
remotely.

## Outcome questions

No telemetry is needed to operate v1. Product evaluation uses explicit tester
feedback and aggregate Google Play technical reports. If app-originated
measurement is proposed later, it must reopen S3/S4 and justify the minimum
events against these outcome questions before any SDK or collection is added:

1. Do players finish the tutorial and understand the scarce-piece decision?
2. Do they voluntarily solve, replay, or request another generated route?
3. Where do players abandon or restart by difficulty?
4. Are solve time and correction count consistent with the intended challenge?
5. Do crashes, ANRs, or generator failures block a complete route?

None of those outcomes authorizes user-level tracking, persistent identifiers,
raw interaction streams, advertising data, or child profiling.

## Permissions and platform services

- Release main manifest: `android.permission.VIBRATE` only, used for optional
  local haptic feedback controlled by the in-game toggle.
- Debug/profile manifests add `INTERNET` only for Flutter development tooling;
  strict release inspection must continue to reject an unexpected production
  network permission.
- Game audio uses packaged local WAV files and Android media volume.
- Automatic Protection and Play App Signing are Google Play distribution
  services, not embedded game analytics.
- Play Integrity API is intentionally not integrated for v1.

Any account, SDK, network endpoint, new permission, analytics event, ad,
purchase, cloud save, or remote control invalidates this contract and requires
owner approval plus refreshed Families, privacy, data-safety, and failure-path
review before implementation.
