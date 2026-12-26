#!/bin/bash
# Builds recovery_permissive.img from the freshly built recovery.img: ONLY the kernel cmdline changes
# (androidboot.selinux=permissive is appended); kernel, ramdisk, dtb and dtbo are byte-identical.
# The AVB hash footer is removed before the header is patched and re-added afterwards with the same
# test key, algorithm, rollback index and properties that the build used (BOARD_AVB_RECOVERY_*).
set -e
AERA="$GITHUB_WORKSPACE/aera"
IMG="${IMG:-$AERA/out/target/product/x1s/recovery.img}"
OUT="${OUT:-$GITHUB_WORKSPACE/variants}"; mkdir -p "$OUT"
AVBDIR="${AVBDIR:-$AERA/external/avb}"
PARTITION_SIZE="${PARTITION_SIZE:-69009408}"   # BOARD_RECOVERYIMAGE_PARTITION_SIZE
python3 - "$IMG" "$OUT" "$AVBDIR" "$PARTITION_SIZE" <<'PY'
import sys, re, shutil, struct, subprocess, pathlib
img, out, avbdir, psize = sys.argv[1], pathlib.Path(sys.argv[2]), pathlib.Path(sys.argv[3]), sys.argv[4]
avb = next(avbdir.glob('avbtool*'))
key = avbdir / 'test/data/testkey_rsa4096.pem'
tmp = pathlib.Path('/tmp/recovery_permissive.img')
shutil.copy(img, tmp)

def run(*a):
    return subprocess.run(['python3', str(avb), *a], capture_output=True, text=True, check=True).stdout

info = run('info_image', '--image', str(tmp))
footer = 'Footer version' in info
if footer:
    algo = re.search(r'Algorithm:\s+(\S+)', info).group(1)
    rollback = re.search(r'Rollback Index:\s+(\d+)', info).group(1)
    props = re.findall(r"^\s*Prop: (\S+) -> '(.*)'$", info, re.M)
    loc = re.search(r'Rollback Index Location:\s+(\d+)', info)
    run('erase_footer', '--image', str(tmp))

data = bytearray(tmp.read_bytes())
if data[:8] != b'ANDROID!':
    sys.exit('not an Android boot image')
version = struct.unpack_from('<I', data, 40)[0]
if version <= 2:
    fields = [(64, 512), (608, 1024)]          # cmdline, extra_cmdline
elif version in (3, 4):
    fields = [(44, 1536)]                      # cmdline only
else:
    sys.exit('unsupported boot header version %d' % version)
parts = [bytes(data[o:o + n]).split(b'\0')[0] for o, n in fields]
full = b''.join(parts)
flag = b'androidboot.selinux=permissive'
if flag not in full:
    # The kernel joins cmdline and extra_cmdline, so the flag may go into whichever field has room.
    for (o, n), cur in zip(fields, parts):
        new = (cur + b' ' + flag) if cur else flag
        if len(new) < n:
            data[o:o + n] = new.ljust(n, b'\0')
            break
    else:
        sys.exit('no room in the boot header cmdline fields')
tmp.write_bytes(data)

if footer:
    cmd = ['add_hash_footer', '--image', str(tmp), '--partition_size', psize, '--partition_name', 'recovery',
           '--algorithm', algo, '--key', str(key), '--rollback_index', rollback]
    if loc: cmd += ['--rollback_index_location', loc.group(1)]
    for k, v in props: cmd += ['--prop', f'{k}:{v}']
    run(*cmd)
shutil.copy(tmp, out / 'recovery_permissive.img')
final = bytearray((out / 'recovery_permissive.img').read_bytes())
shown = b''.join(bytes(final[o:o + n]).split(b'\0')[0] for o, n in fields)
print('cmdline:', shown.decode(), '| header v%d | footer %s | size %d' % (version, 'yes' if footer else 'no', len(final)))
PY
