# ADR 0002: Isolate Android release signing

- Status: Accepted and implemented
- Date: 2026-08-31
- Updated: 2026-09-01

## Context

The normal Kubernetes runner executes repository code and Flutter/Gradle plugins.
Giving that long-lived runner an upload keystore would expose the key to build
code and persistent caches. Committing `android/key.properties`, streaming a
keystore with the source snapshot, or falling back to debug signing is not
acceptable.

The first Route Forge implementation also exposed a second boundary: a correctly
isolated signature is insufficient if the signed binary came from a transient,
dirty source snapshot. Release signing therefore has to consume an immutable
candidate identity, not whichever worktree artifact happens to be newest.

## Decision

Use two distinct stages after prototype GO activates the release contract:

1. `release snapshot` requires clean committed source and retains a
   content-addressed archive/manifest. The normal runner compiles an explicitly
   unsigned release AAB from that candidate source. The Gradle
   variant permits this only with the non-secret `gfUnsignedRelease=true`
   property and rejects every ordinary release invocation.
2. The NAS creates a canonical content-addressed signing request that binds the
   active contract, current snapshot/archive, Git commit/tree, deterministic
   build-source hash, package/version, capability profile, exact unsigned AAB
   and runner checksum sidecar, and one output path. The signer validates this
   request entirely before reading 1Password or contacting Kubernetes.
3. A short-lived Kubernetes Job signs that AAB with `jarsigner`. The NAS streams
   the AAB, keystore, password files, and alias directly into the running
   container over authenticated `kubectl exec`. The Job uses only memory-backed
   working storage, has no network or PVC, and returns the signed AAB by
   checksum before it is deleted.

The signed result is accepted only when its SHA-256, package, version, upload
certificate, ABI/alignment evidence, clean source commit/archive, and active
release contract all agree with the signed build receipt and immutable release
plan. Signing is performed once after MVP freeze; repeated work-in-progress
signing is not release evidence.

The upload key is materialized from the approved external secret store on NAS
tmpfs only for that run. Passwords are passed as files, never command arguments,
environment variables, logs, Git files, Obsidian notes, or chat. The normal
runner, Gradle, Flutter plugins, and shared caches never receive the key.

Upload-key provisioning and signing for direct closed testing, or an explicitly
needed internal diagnostic, are `AUTO_WITHIN_CONTRACT` when the approved release
contract explicitly includes them. The tool derives a game-specific alias and
certificate subject from validated game/publisher identity; it must never
hardcode another game's name.
The contract does not authorize an upload to production or widen product scope.

No signing credential is submitted to the Kubernetes API as a Secret, so it is
not persisted in etcd and does not depend on cluster Secret-at-rest encryption.
Before a real key enters a signer Pod, a dedicated release namespace must
enforce Restricted Pod Security, default-deny ingress and egress, and zero
workload RBAC. The signer uses a pinned image, runs as non-root with no
service-account token or Linux capabilities, has a read-only root filesystem,
an active deadline, memory-only storage, and cleanup-on-failure recovery.

Google Play App Signing remains distinct: this upload key signs the AAB sent to
Play; Google's separate app-signing key signs the APKs delivered to devices.
Only public certificate fingerprints are repository/release evidence.

## Consequences

- `./tool/gf build <game> android-bundle` remains fail-closed until the isolated
  signer and cleanup test pass, the active release contract authorizes signing,
  and complete secret-store references and public certificate identity are
  present.
- Debug builds need no credentials and continue on the normal runner.
- Route Forge's owner-authorized upload key was generated on NAS tmpfs, stored
  in 1Password, retrieved with binary-safe round-trip verification, and used by
  the isolated signer. Plaintext material is destroyed after every operation.
- `./tool/gf signer test` proves the isolated transfer, signing, verification,
  checksum return, and cleanup path with a generated two-day throwaway key. It
  must leave no Job, Pod, Secret, or persistent volume in the release namespace.
- `./tool/gf signer credential-doctor <game>` reads the configured binary
  attachments into NAS tmpfs, verifies the keystore and certificate against the
  committed fingerprint, and cleans them up without mutating 1Password or
  Kubernetes.
- Upload-key provisioning uses a per-game single-writer lock. A retry reconciles
  exactly one canonical-title 1Password item and cryptographically verifies its
  package, Play app ID, alias, private key, certificate fingerprint, and expiry;
  it never creates a replacement merely because an earlier response was lost.
  The stable public identity is retained as a content-addressed non-secret
  receipt under the game docs.
- A signed AAB is accepted only after strict bundle inspection records its
  package/version, SHA-256, upload-certificate fingerprint, ABI set, and 16 KiB
  alignment evidence, and the release plan binds it to retained clean source.
- Signing retains a content-addressed result receipt and verifies that every
  non-signature AAB entry is byte-identical to the requested unsigned artifact.
  The host signs from a private read-only copy whose hash is checked before and
  after transfer. A safe retry first deletes and proves absence of any residual
  signer Job, then revalidates and reuses the exact signed output/receipt without
  re-reading the production credential or starting another signer workload. The
  Job removes credential inputs before advertising completion; its deadline and
  TTL are bounded crash fallbacks, not replacements for immediate host cleanup.
- After closed activation, optional delivery diagnostics may download the
  plan-bound Play-generated universal APK, verify the app-signing certificate and
  delivery receipt, and exercise that APK on the pinned 16 KiB runtime. Generated
  metadata alone does not prove the binary Play will deliver, but this diagnostic
  does not delay tester availability or require an internal-track stage.
- The first end-to-end Route Forge run produced a verified upload-key-signed AAB
  without exposing signing material to the normal runner or persisting it on
  the NAS or in Kubernetes. A later, separately authorized Play operation placed
  that AAB on internal testing. Because its original dirty-worktree source tar
  was not retained, its tracked release state marks it non-reproducible and
  requires a clean replacement before another binary upload.

## References

- [Android command-line build and signing](https://developer.android.com/build/building-cmdline)
- [Google Play App Signing](https://support.google.com/googleplay/android-developer/answer/9842756)
- [Kubernetes Secret good practices](https://kubernetes.io/docs/concepts/security/secrets-good-practices/)
- [JDK 21 `jarsigner`](https://docs.oracle.com/en/java/javase/21/docs/specs/man/jarsigner.html)
