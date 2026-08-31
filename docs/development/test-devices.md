# Physical test devices

## Default Android device

The default physical game-test device is **Honor V5 (HONOR MBH-N49)**. It is a
foldable running Android 16 / API 36 and is paired with the NAS `codex` host for
wireless debugging. Non-secret discovery data lives in
`config/test-devices.yaml`; ADB private keys remain host-local.
The endpoint is a discovery hint and may rotate when wireless debugging is
restarted; update it after reconnecting if mDNS does not recover automatically.
For a one-off rotated port, an agent may use
`GF_ADB_ENDPOINT=<ip:port> ./tool/gf device status` without changing the file.

The owner intentionally enables Wireless debugging only for an active test
session. Before every install, run, or smoke command, the agent asks the owner
to enable it and waits for confirmation. The retained NAS pairing normally
survives; do not request a pairing code merely because the port rotated, and do
not pair the phone to Kubernetes. The CLI checks connectivity before starting
the cluster build and discovers the current connection port through mDNS.

The 2026-08-31 baseline used the closed/outer display at 1060×2376 and density
480. The inactive inner display reported 2172×2352. The device supports flat,
half-open, closed, and rear states. Test important UI on both outer and inner
surfaces once there is real gameplay.

The runtime reports a 4 KiB kernel page size, so this phone cannot provide the
required 16 KiB runtime proof. Use it for normal physical-device behavior,
foldable layout, lifecycle, input, and installation evidence; obtain 16 KiB
evidence on a separate compatible device or emulator at production commitment.

Agent commands are non-interactive:

```bash
./tool/gf device status
./tool/gf device install endless-blocks
./tool/gf device smoke endless-blocks
```

`device install` always consumes an APK compiled by the Kubernetes runner. It
never invokes a local Flutter build.
