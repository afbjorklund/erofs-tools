#!/bin/sh
# unerofs.sh - extract an EROFS filesystem image (unsquashfs-like)
# Maps unsquashfs-style CLI options to erofs-utils fsck.erofs --extract.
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
 -o[ffset] <bytes>      skip <bytes> at start of IMAGE
 -f[orce]               allow extraction to root
 -[no-]xattrs           whether to dump extended attributes (default off)
 -q[uiet]               quiet execution
 -V                     print version number

Filesystem listing options:
 -l[s]                  list filesystem, but do not extract files
 -ll[s]                 list filesystem with file attributes

EOF
	exit 0
}

err() { echo "$0: $*" >&2; exit 1; }

dest=""
force=false
xattrs=""
verbose=1
offset=""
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
		-o)
			offset="$2"; shift 2 ;;
		-o*)
			offset="${1#-o}"; shift ;;
		--offset=*)
			offset="${1#--offset=}"; shift ;;
		--offset)
			offset="$2"; shift 2 ;;
		-f|--force)
			force=true; shift ;;
		-f*)
			force=true; shift ;;
		-xattrs)
			xattrs="--xattrs"; shift ;;
		-no-xattrs)
			xattrs="--no-xattrs"; shift ;;
		-q|--quiet)
			verbose=0; shift ;;
		-n|-no-progress)
			# squashfs progress flag; erofs does not display progress; silently ignore
			shift ;;
		-q*)
			verbose=0; shift ;;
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

if [ -n "$offset" ]; then
	args="$args --offset=$offset"
fi

if [ "$force" = true ]; then
	args="$args --force"
fi

if [ -n "$xattrs" ]; then
	args="$args $xattrs"
fi

if [ "$verbose" = 0 ]; then
	args="$args -d 0"
fi

exec "$EROFS_FSCK" $args "$image"
