# river-builds

Unofficial x86_64 builds of the [River Wayland compositor](https://codeberg.org/river/river) for Arch Linux. The upstream project maintains River. This repository builds snapshots of its `main` branch with Xwayland, `ReleaseSafe`, LLVM and baseline x86_64 instructions. The Arch package recipe lives in [aur-auto](https://github.com/xifan2333/aur-auto/tree/main/pkgs/river-git-bin).

## Releases

The snapshot workflow checks upstream daily at 21:17 UTC. On `main`, scheduled runs publish a GitHub prerelease for a new commit after the build and tests pass. A manual run defaults to an artifact preview. Enable `publish` on a manual run to publish the first snapshot immediately. Existing release tags are skipped.

Each tag `v<VERSION>` has three assets.

- `river-<VERSION>-x86_64.tar.zst` contains the installation tree under `binary/usr`.
- `river-<VERSION>-source.tar.zst` contains the corresponding River checkout, Zig dependencies, license notices and build script under `source/`. GitHub’s automatically generated source links contain only this repository’s files.
- `SHA256SUMS` covers both archives.

`VERSION` combines the upstream manifest version, full Git revision count and 12-character commit prefix. The binary includes the full upstream commit in `usr/share/licenses/river-git-bin/UPSTREAM_COMMIT`.

## Local build

Use Arch Linux x86_64 with `base-devel`, `git`, the Zig version required by River, `scdoc`, `wayland-protocols`, `libevdev`, `libinput`, `libxkbcommon`, `pixman`, `wayland`, `wlroots0.20` and `xorg-xwayland`. Use a full Git checkout so the revision count is available.

```sh
git clone --single-branch --branch main https://codeberg.org/river/river.git river
./build.sh river dist
(cd dist && sha256sum -c SHA256SUMS)
```

To rebuild from a release, download both assets and `SHA256SUMS` into a fresh directory. Use the Zig version recorded in the source archive.

```sh
sha256sum -c SHA256SUMS
tar --zstd -xf river-*-source.tar.zst
cat source/ZIG_VERSION
./source/build.sh source dist
```

## Distribution

River is GPL-3.0-only. Its protocol definitions are MIT licensed and its documentation uses CC-BY-SA-4.0. Consult `source/LICENSES/` and the individual files for notices. Keep the matching source archive available with each binary distribution. Publish the first complete release before pushing the corresponding `PKGBUILD` to `aur-auto`, which validates the public download.
