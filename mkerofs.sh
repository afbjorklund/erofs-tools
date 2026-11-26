#!/bin/sh
# mkerofs.sh - create an EROFS filesystem image (mksquashfs-like)
# Maps squashfs-style CLI options to erofs-utils mkfs.erofs equivalents.
set -e

EROFS_MKFS="${EROFS_MKFS:-mkfs.erofs}"

usage() {
	cat <<EOF
Usage: $0 [OPTIONS] IMAGE SOURCE
Create an EROFS filesystem image from SOURCE.

General options:
 -V, --version          print version and exit
 -h, --help             display this help
 -b#                    set block size to # (default: page size)
 -d<0-9>                verbosity: 0=quiet, 9=verbose (default 1)
 -x#                    xattr tolerance: <0 disables xattrs; default 2
 -z compressor          compressor (lz4/zstd/lzma/deflate)
 -n                     no progress (silently ignored; erofs does not display progress)
 -comp <comp>           alias for -z (squashfs compatibility)
 -L label               volume label (maximum 15 bytes)
 -T#                    fixed UNIX timestamp
 -U uuid                filesystem UUID
 --force-uid=#          set all file uids to #
 --force-gid=#          set all file gids to #
 --all-root             make all files owned by root
 --compress-hints=F     per-file compression hints file
 -noappend              do not append to an existing image (no-op; erofs does not support appending)

Supported compressors: lz4, zstd, lzma, deflate
EOF
	exit 0
}

err() { echo "$0: $*" >&2; exit 1; }

block_size=""
verbosity=""
xattr_tol=""
compressor=""
compress_level=""
volume_label=""
timestamp=""
uuid_str=""
force_uid=""
force_gid=""
all_root=false
compress_hints=""

while [ $# -gt 0 ]; do
	case "$1" in
		-V|--version)
			echo "mkerofs (erofs-tools)"
			exit 0
			;;
		-h|--help)
			usage
			;;
		-b)
			block_size="$2"; shift 2 ;;
		-b*)
			block_size="${1#-b}"; shift ;;
		-d)
			verbosity="$2"; shift 2 ;;
		-x)
			xattr_tol="$2"; shift 2 ;;
		-n|--no-progress)
			# squashfs progress flag; erofs does not display progress; silently ignore
			shift ;;
		-z|-Z)
			compressor="$2"; shift 2 ;;
		-comp)
			compressor="$2"; shift 2 ;;
		-Xcompression-level)
			compress_level="$2"; shift 2 ;;
		-L)
			volume_label="$2"; shift 2 ;;
		-T)
			timestamp="$2"; shift 2 ;;
		-U)
			uuid_str="$2"; shift 2 ;;
		--force-uid=*)
			force_uid="${1#--force-uid=}"; shift ;;
		--force-gid=*)
			force_gid="${1#--force-gid=}"; shift ;;
		--all-root)
			all_root=true; shift ;;
		--force-uid)
			force_uid="$2"; shift 2 ;;
		--force-gid)
			force_gid="$2"; shift 2 ;;
		--compress-hints=*)
			compress_hints="${1#--compress-hints=}"; shift ;;
		-noappend)
			# squashfs-only flag; erofs does not support appending
			shift ;;
		-*)
			err "unknown option: $1" ;;
		*)
			break ;;
	esac
done

if [ $# -lt 2 ]; then
	err "missing IMAGE or SOURCE"
fi

image="$1"; shift
source="$1"; shift

# Build mkfs.erofs arg list
args=""

if [ -n "$block_size" ]; then
	args="$args -b $block_size"
fi

if [ -n "$verbosity" ]; then
	args="$args -d $verbosity"
fi

if [ -n "$xattr_tol" ]; then
	args="$args -x $xattr_tol"
fi

if [ -n "$compressor" ]; then
	case "$compressor" in
		gzip)    compressor="deflate" ;;
		lz4)     compressor="lz4" ;;
		zstd)    compressor="zstd" ;;
		xz)      compressor="lzma" ;;
		lzma)    compressor="lzma" ;;
		deflate) compressor="deflate" ;;
		*)
			err "unsupported compressor: $compressor (supported: lz4, zstd, lzma, deflate)" ;;
	esac
	if [ -n "$compress_level" ]; then
		args="$args -z $compressor,level=$compress_level"
	else
		args="$args -z $compressor"
	fi
fi

if [ -n "$volume_label" ]; then
	args="$args -L \"$volume_label\""
fi

if [ -n "$timestamp" ]; then
	args="$args -T $timestamp"
fi

if [ -n "$uuid_str" ]; then
	args="$args -U $uuid_str"
fi

if [ -n "$force_uid" ]; then
	args="$args --force-uid=$force_uid"
fi

if [ -n "$force_gid" ]; then
	args="$args --force-gid=$force_gid"
fi

if [ "$all_root" = true ]; then
	args="$args --all-root"
fi

if [ -n "$compress_hints" ]; then
	args="$args --compress-hints=$compress_hints"
fi

# shellcheck disable=SC2086
exec "$EROFS_MKFS" $args "$image" "$source"
