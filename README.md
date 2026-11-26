# erofs-tools

Drop-in replacement tools for EROFS, providing `mksquashfs`/`unsquashfs`-like
commands that operate on EROFS images instead of SquashFS images.

## Commands

### mkerofs

Create an EROFS filesystem image from a directory.

```bash
mkerofs image.erofs source_dir/
```

Options:
- `-b#` — block size
- `-d<0-9>` — verbosity
- `-z compressor` — compressor (lz4, zstd, lzma, deflate)
- `-comp <comp>` — alias for `-z` (squashfs compatibility; e.g. `gzip` → `deflate`)
- `-Xcompression-level <level>` — compression level for `-z` (e.g. `-comp gzip -Xcompression-level 1` → `-z deflate,level=1`)
- `-noappend` — do not append to an existing image (no-op; erofs does not support appending)
- `-L label` — volume label
- `-T#` — fixed UNIX timestamp
- `-U uuid` — filesystem UUID
- `--force-uid=#` / `--force-gid=#` — force ownership
- `--all-root` — all files owned by root
- `--compress-hints=F` — per-file compression hints file

Compressor mappings: `gzip` → `deflate`, `lz4` → `lz4`, `zstd` → `zstd`, `xz` → `lzma`, `lzma` → `lzma`.

### unerofs

Extract an EROFS image to a directory.

```bash
unerofs -d dest_dir image.erofs
```

Options:
- `-d DEST` — extract to DEST
- `-f[orce]` — allow extraction to root
- `-xattrs` / `-no-xattrs` — whether to extract extended attributes (default off)
- `-q[uiet]` — quiet execution
- `-o[ffset] <bytes>` — skip `<bytes>` at start of IMAGE
- `-l[s]` — list filesystem, but do not extract files
- `-ll[s]` — list filesystem with file attributes

## Backend

Both tools are shell wrappers around the `erofs-utils` library:
- **`mkfs.erofs`** — builds an EROFS image (supports multiple compressors, block size, xattrs, etc.)
- **`fsck.erofs --extract`** — extracts an EROFS image to a directory

https://git.kernel.org/pub/scm/linux/kernel/git/xiang/erofs-utils.git

The on-disk format differs from SquashFS (EROFS pcluster/block compression vs SquashFS fragment compression).

## Building

No compilation required — the tools are shell scripts. Install with:

```bash
make install
```

## License

MIT
