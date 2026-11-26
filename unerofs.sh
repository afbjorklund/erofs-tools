#!/bin/sh
# unerofs.sh - extract an EROFS filesystem image (unsquashfs-like)
# Maps squashfs-style CLI options to erofs-utils fsck.erofs --extract.
set -e

EROFS_FSCK="${EROFS_FSCK:-fsck.erofs}"
EROFS_DUMP="${EROFS_DUMP:-dump.erofs}"

usage() {
	cat <<EOF
Usage: $0 [OPTIONS] IMAGE [DEST]
Extract an EROFS filesystem image to DEST (default: current directory).

General options:
 -V, --version          print version and exit
 -h, --help             display this help
 -d DEST                extract to DEST
 -f                     force extraction to root
 -o                     overwrite existing files
 -p                     preserve ownership and permissions
 --user-xattrs          preserve user-defined extended attributes (xattr tolerance default)
 --no-preserve          do not preserve ownership/permissions
 -l                     list directory contents (like unsquashfs -l)
 -ll                    long listing of directory contents

Supported compressors (read-only, auto-detected): lz4, zstd, lzma, deflate
EOF
	exit 0
}

err() { echo "$0: $*" >&2; exit 1; }

dest=""
force=false
overwrite=false
preserve=true
list_mode=""

# Handle listing modes before parsing other options
while [ $# -gt 0 ]; do
	case "$1" in
		-l)
			list_mode="l"; shift ;;
		-ll)
			list_mode="ll"; shift ;;
		-V|--version)
			echo "unerofs (erofs-tools)"
			exit 0
			;;
		-h|--help)
			usage
			;;
		-d)
			dest="$2"; shift 2 ;;
		-d*)
			dest="${1#-d}"; shift ;;
		-f)
			force=true; shift ;;
		-o)
			overwrite=true; shift ;;
		-p)
			preserve=true; shift ;;
		--user-xattrs)
			# erofs extracts xattrs by default; silently accepted for compatibility
			shift ;;
		--no-preserve)
			preserve=false; shift ;;
		-*)
			err "unknown option: $1" ;;
		*)
			break ;;
	esac
done

# Listing mode: show directory contents without extraction
if [ -n "$list_mode" ]; then
	if [ $# -lt 1 ]; then
		err "missing IMAGE"
	fi
	image="$1"; shift
	echo "Listing EROFS image: $image"
	if [ "$list_mode" = "ll" ]; then
		# Long listing: show superblock + directory
		"$EROFS_DUMP" -S --ls --path / "$image"
	else
		"$EROFS_DUMP" --ls --path / "$image"
	fi
	exit $?
fi

if [ $# -lt 1 ]; then
	err "missing IMAGE"
fi

image="$1"; shift

if [ $# -gt 0 ]; then
	dest="$1"; shift
fi

if [ -z "$dest" ]; then
	dest="."
fi

args="--extract=$dest"

if [ "$force" = true ]; then
	args="$args --force"
fi

if [ "$overwrite" = true ]; then
	args="$args --overwrite"
fi

if [ "$preserve" = true ]; then
	args="$args --preserve"
else
	args="$args --no-preserve"
fi

exec "$EROFS_FSCK" $args "$image"
