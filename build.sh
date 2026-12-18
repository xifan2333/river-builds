#!/usr/bin/env bash
# Build the binary and corresponding source for a single River commit.
set -euo pipefail

checkout=$(realpath "${1:?Usage: build.sh CHECKOUT OUTPUT_DIR}")
mkdir -p "${2:?Missing output directory}"
out=$(realpath "$2")
[[ $(uname -m) == x86_64 ]] || {
	echo 'Requires x86_64 Arch Linux' >&2
	exit 1
}
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/source" "$work/binary"
if [[ -f $checkout/UPSTREAM_COMMIT && -d $checkout/zig-pkg ]]; then
	cp -a "$checkout/." "$work/source/"
else
	[[ $(git -C "$checkout" rev-parse --is-shallow-repository) == false ]] || {
		echo 'A full River checkout is required for the revision count' >&2
		exit 1
	}
	commit=$(git -C "$checkout" rev-parse HEAD)
	git -C "$checkout" archive "$commit" | tar -x -C "$work/source"
	git -C "$checkout" show -s --format='%H %ct' "$commit" >"$work/source/UPSTREAM_COMMIT"
	git -C "$checkout" rev-list --count "$commit" >>"$work/source/UPSTREAM_COMMIT"
	cp "${BASH_SOURCE[0]}" "$work/source/build.sh"
fi

cd "$work/source"
read -r commit epoch <UPSTREAM_COMMIT
revision=$(tail -1 UPSTREAM_COMMIT)
version=$(awk -F'"' '/^    \.version = / {print $2; exit}' build.zig.zon)
[[ $commit =~ ^[a-f0-9]{40}$ && $epoch =~ ^[0-9]+$ && $revision =~ ^[0-9]+$ && $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-dev)?$ ]] || {
	echo 'Invalid upstream version or commit metadata' >&2
	exit 1
}
pkgver="${version/-/}.r${revision}.g${commit:0:12}"
export SOURCE_DATE_EPOCH="$epoch"
# Keep all fetched dependencies in the corresponding source archive.
export ZIG_LOCAL_PKG_DIR="$PWD/zig-pkg"
if [[ ! -d zig-pkg ]]; then
	zig build --fetch=all
fi
flags=(-Dllvm -Dcpu=baseline -Dpie -Dstrip -Doptimize=ReleaseSafe -Dxwayland -Dman-pages
	"-Dversion-string=${version}.${revision}+${commit:0:12}")
zig build test --summary all "${flags[@]}"
DESTDIR="$work/binary" zig build --summary all --prefix /usr "${flags[@]}"
"$work/binary/usr/bin/river" -version
install -Dm644 contrib/river.desktop -t "$work/binary/usr/share/wayland-sessions"
licenses="$work/binary/usr/share/licenses/river-git-bin"
install -Dm644 LICENSES/*.txt UPSTREAM_COMMIT -t "$licenses"
for file in zig-pkg/*/LICENSE; do
	install -m644 "$file" "$licenses/$(basename "$(dirname "$file")").txt"
done
cp -a doc/river.1.scd "$licenses/"
zig version >ZIG_VERSION
cd "$work"
for type in source binary; do
	suffix=source
	if [[ $type == binary ]]; then suffix=x86_64; fi
	tar --sort=name --mtime="@$epoch" --owner=0 --group=0 --numeric-owner --exclude=.zig-cache \
		--zstd -cf "$out/river-$pkgver-$suffix.tar.zst" "$type"
done
cd "$out"
sha256sum "river-$pkgver-"{x86_64,source}.tar.zst >SHA256SUMS
printf '%s\n' "$pkgver" >VERSION
printf '%s\n' "$commit" >COMMIT
