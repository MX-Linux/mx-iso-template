#!/usr/bin/env bash
set -euo pipefail

ME=${0##*/}

usage() {
    cat <<'EOF'
Usage:
  ./build.sh --arch [--out <dir>]

Options:
  --arch        Build the Arch ISO template tarball.
  --out <dir>   Output directory (default: ./arch).
  -h, --help    Show this help.
EOF
}

mode=
out_dir=

while (( $# )); do
    case $1 in
        --arch) mode=arch; shift ;;
        --out) out_dir=${2:-}; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "$ME: unknown argument: $1" >&2; usage; exit 2 ;;
    esac
done

[[ -n $mode ]] || { usage; exit 2; }

script_dir=$(cd "$(dirname "$0")" && pwd)
template_dir="$script_dir/arch-iso-template"
out_dir=${out_dir:-"$script_dir/arch"}

[[ -d $template_dir ]] || { echo "$ME: missing $template_dir" >&2; exit 2; }

# Extract version from debian/changelog
version=$(head -1 "$script_dir/debian/changelog" | sed 's/.*(\([^)]*\)).*/\1/')

mkdir -p "$out_dir"

case $mode in
    arch)
        # Create temporary package build directory
        pkgbuild_dir=$(mktemp -d)
        pkg_dir="$pkgbuild_dir/pkg"

        # Copy GRUB customization from mx template
        chmod -R u+w "$template_dir/boot/grub/"
        cp -r "$script_dir/mx-iso-template/boot/grub/config" "$template_dir/boot/grub/"
        cp -r "$script_dir/mx-iso-template/boot/grub/fonts" "$template_dir/boot/grub/"
        cp -r "$script_dir/mx-iso-template/boot/grub/theme" "$template_dir/boot/grub/"
        cp "$script_dir/mx-iso-template/boot/grub/efi.img" "$template_dir/boot/grub/"
        cp "$script_dir/mx-iso-template/boot/grub/grubenv.cfg" "$template_dir/boot/grub/"
        cp "$script_dir/mx-iso-template/boot/grub/loopback.cfg" "$template_dir/boot/grub/"
        cp "$script_dir/mx-iso-template/boot/grub/unicode.pf2" "$template_dir/boot/grub/"

        # Create the source tarball first to get checksums
        tar --owner=0 --group=0 -czf "$pkgbuild_dir/iso-template.tar.gz" -C "$template_dir" .
        cp "$template_dir/arch/README" "$pkgbuild_dir/README"

        # Calculate checksums
        tar_sum=$(sha256sum "$pkgbuild_dir/iso-template.tar.gz" | cut -d' ' -f1)
        readme_sum=$(sha256sum "$pkgbuild_dir/README" | cut -d' ' -f1)

        # Create PKGBUILD
        cat > "$pkgbuild_dir/PKGBUILD" << EOF
pkgname=mx-iso-template-arch
pkgver=$version
pkgrel=1
pkgdesc="Arch ISO template for MX/antiX snapshot and remaster workflows"
arch=('any')
license=('GPL')
source=('iso-template.tar.gz'
        'README')
sha256sums=('$tar_sum'
            '$readme_sum')

package() {
    install -Dm644 "\$srcdir/iso-template.tar.gz" \
        "\$pkgdir/usr/lib/iso-template/arch/iso-template.tar.gz"

    install -Dm644 "\$srcdir/README" \
        "\$pkgdir/usr/share/doc/\$pkgname/README.arch-layout"
}
EOF

        # Create the source tarball
        tar --owner=0 --group=0 -czf "$pkgbuild_dir/iso-template.tar.gz" -C "$template_dir" .

        # Copy README
        cp "$template_dir/arch/README" "$pkgbuild_dir/README"

        # Build the package
        cd "$pkgbuild_dir"
        makepkg -f --noconfirm

        # Move the package to output directory
        mv *.pkg.tar.* "$out_dir/"
        package_file=$(ls "$out_dir"/*.pkg.tar.* | head -1)
        echo "$ME: wrote $package_file"

        # Cleanup
        rm -rf "$pkgbuild_dir"
        ;;
esac
