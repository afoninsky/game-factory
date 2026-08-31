# ADR 0002: Isolate Android release signing

- Status: Proposed for production commitment
- Date: 2026-08-31

## Context

The normal Kubernetes runner executes repository code and Flutter/Gradle plugins.
Giving that long-lived runner an upload keystore would expose the key to build
code and persistent caches. Committing `android/key.properties`, streaming a
keystore with the source snapshot, or falling back to debug signing is not
acceptable.

The current prototype has no permanent package identity and is deliberately
publishing-ineligible, so no real upload key or Play app should exist yet.

## Decision

Use two distinct stages after production commitment:

1. The normal runner compiles an explicitly unsigned release AAB. The Gradle
   variant permits this only with the non-secret `gfUnsignedRelease=true`
   property and rejects every ordinary release invocation.
2. A short-lived Kubernetes Job signs that AAB with `jarsigner`. The Job mounts
   a one-run Secret read-only, uses only memory-backed working storage, has no
   network or PVC, and returns the signed AAB by checksum before the Job and
   Secret are deleted.

The upload key is materialized from the approved external secret store on NAS
tmpfs only for that run. Passwords are passed as files, never command arguments,
environment variables, logs, Git files, Obsidian notes, or chat. The normal
runner, Gradle, Flutter plugins, and shared caches never receive the key.

Before a real key enters Kubernetes, a dedicated release namespace must enforce
Restricted Pod Security, default-deny ingress and egress, narrow RBAC, and
verified K3s Secret-at-rest encryption. The signer uses a pinned image, runs as
non-root with no service-account token or Linux capabilities, has a read-only
root filesystem, an active deadline, and cleanup-on-failure recovery.

Google Play App Signing remains distinct: this upload key signs the AAB sent to
Play; Google's separate app-signing key signs the APKs delivered to devices.
Only public certificate fingerprints are repository/release evidence.

## Consequences

- `./tool/gf build <game> android-bundle` must remain fail-closed until the
  isolated signer and its cleanup test are implemented and the owner approves a
  permanent package identity.
- Debug builds need no credentials and continue on the normal runner.
- At production commitment, the owner must authorize upload-key generation,
  encrypted backup, secret-store placement, Play App Signing, and the hardened
  release namespace. No signing credential is needed now.
- A signed AAB is accepted only after strict bundle inspection records its
  package/version, SHA-256, upload-certificate fingerprint, ABI set, and 16 KiB
  alignment evidence.

## References

- [Android command-line build and signing](https://developer.android.com/build/building-cmdline)
- [Google Play App Signing](https://support.google.com/googleplay/android-developer/answer/9842756)
- [Kubernetes Secret good practices](https://kubernetes.io/docs/concepts/security/secrets-good-practices/)
- [JDK 21 `jarsigner`](https://docs.oracle.com/en/java/javase/21/docs/specs/man/jarsigner.html)
