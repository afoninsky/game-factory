# Test catalogue

The test catalogue is a read-only Bun web service for retained Games Factory
builds. It discovers games from `games/*/game.yaml`, discovers browser versions
from verified web artifacts in `.gf/artifacts`, and reads changelogs directly
from Git. A valid web build is enough to make a version playable: Google Play
state, a release contract, an APK, and catalogue publication are not required.

The filesystem gate is intentionally narrow. The service accepts
`.gf/artifacts/<game>/<source-sha>/web/web-release.tar.gz` only when its adjacent
`.sha256` sidecar is valid, its paths are safe, and its `web/version.json`
contains a valid SemVer and build number. It extracts accepted archives into
ephemeral runtime storage and never writes to the repository. Discovery happens
at startup, so restart the service after producing a new web build.

The public identity is SemVer (`0.1.2`). Android `versionCode` remains visible
as build detail and is verified during publication; it is not part of the
catalogue URL. The Report a bug action is derived from the repository's GitHub
`origin` and links to its new-issue page. The collapsed Changes row keeps the
newest commit visible; expanding it shows only commits that touched the selected
game's `games/<slug>` directory. Each build also shows the web artifact's
generation/file timestamp in the tester's local timezone. App icons come from
the repository's declared Play asset when present, then the Flutter web manifest;
a letter fallback is used when neither exists. The player toolbar can open the
bare game in a separate resizable window for viewport and device-size testing.

## Run locally

```sh
cd test-catalogue
bun install --frozen-lockfile
bun test
bun run start
```

The local default is <http://127.0.0.1:8080>. Set `HOST=0.0.0.0` only when the
service must be reachable from another machine.

## Optionally publish a matching APK

Publication is needed only to attach a downloadable APK to a browser version.
It is an offline preparation step and the only command that writes catalogue
state. Both input artifacts must live inside the repository, have valid
`.sha256` sidecars, and match the selected release state. APK identity is checked
with the pinned Android `aapt2`; the web archive receives the same strict safety
and completeness checks as automatic filesystem discovery.

```sh
./tool/gf catalogue publish \
  --game route-puzzle \
  --version 0.1.2 \
  --web /absolute/path/to/web-release.tar.gz \
  --apk /absolute/path/to/app-debug.apk
```

Once a SemVer is published it cannot be rebound to different artifacts. A
broken or missing APK publication does not suppress a separately verified
filesystem web build; it only removes the APK download from that version.

## Run with Docker

From the repository root:

```sh
docker build -f test-catalogue/Dockerfile -t games-factory-test-catalogue .
docker run --rm --read-only --cap-drop ALL \
  --security-opt no-new-privileges \
  --tmpfs /tmp:size=2g,mode=1777 \
  -v "$PWD:/repo:ro" \
  -p 127.0.0.1:8080:8080 \
  games-factory-test-catalogue
```

The container receives the whole repository as a read-only bind because Git
history is the changelog source. It exposes only allow-listed manifest fields
and files from verified web builds, APK manifests, and declared game icons; it
never serves the repository tree.

The temporary filesystem holds extracted browser builds. Its 2 GiB limit allows
multiple retained versions; a full temporary filesystem prevents additional
builds from appearing in the catalogue.

Docker Compose binds to loopback by default. To expose the catalogue on one
specific trusted LAN interface, set the address explicitly instead of opening
every host interface:

```sh
GF_CATALOGUE_BIND_ADDRESS=192.168.1.110 \
  docker compose -f test-catalogue/compose.yaml up -d --build
```

The catalogue is then available at <http://192.168.1.110:8080>. There is no
authentication in this MVP, so do not forward this port from the router or bind
it to an untrusted/public interface.

Playable responses keep a restrictive content policy. Flutter CanvasKit may
fetch its framework-managed glyph fallback files directly from
`fonts.gstatic.com`, so that exact origin is allowed for font fetches; other
remote script, media, image, and connection origins remain blocked.

## Kubernetes ingress

`k8s/ingress.yaml` exposes the NAS-hosted service through the cluster's nginx
ingress at <https://games.internal.afoninsky.xyz>. Its selectorless Service and
EndpointSlice point to `192.168.1.110:8080`; TLS uses the existing DNS-01 issuer,
and nginx accepts clients only from `192.168.1.0/24`.

```sh
kubectl apply --server-side -f test-catalogue/k8s/ingress.yaml
```
