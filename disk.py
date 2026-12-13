"""Linux direct I/O benchmark. Only touches a private temporary file."""
import mmap
import os
import random
import tempfile
import time

size = 256 * 1024**2
with tempfile.TemporaryDirectory() as directory:
    path = os.path.join(directory, "disk.tmp")
    fd = os.open(path, os.O_CREAT | os.O_EXCL | os.O_RDWR | os.O_DIRECT, 0o600)
    try:
        buf = mmap.mmap(-1, 1048576)
        buf[:] = os.urandom(len(buf))
        print("mode,round,seconds,MiB_s,IOPS")
        for mode in ["init", "seqread", "seqwrite", "randread", "randwrite"]:
            block = 4096 if mode.startswith("rand") else len(buf)
            view = memoryview(buf)[:block]
            for i in range(1 if mode == "init" else 3):
                offsets = list(range(0, size, block))
                if block == 4096:
                    random.Random(42 + i).shuffle(offsets)
                    offsets = offsets[:16384]
                write = not mode.endswith("read")
                io = os.pwritev if write else os.preadv
                start = time.perf_counter()
                for offset in offsets:
                    if io(fd, [view], offset) != block:
                        raise IOError("short transfer")
                if write:
                    os.fdatasync(fd)
                elapsed = time.perf_counter() - start
                rate = len(offsets) / elapsed
                print(mode, i + 1, elapsed, rate * block / 2**20, rate, sep=",")
    finally:
        os.close(fd)
