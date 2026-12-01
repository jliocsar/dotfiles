# Same patch as the old dev:paper task: byte-length-preserving swaps so the
# asar header offsets stay valid.
import re
import sys

path = sys.argv[1]
data = open(path, "rb").read()
patches = [
    # new BaseWindow({... titleBarOverlay: isMac ? undefined : overlay() })
    (rb"titleBarOverlay:[\w$]+\?void 0:[\w$]+\(\)", b"titleBarOverlay:void 0"),
    # updateTitleBarOverlay(): setTitleBarOverlay throws once there's no overlay
    (
        rb"isDestroyed\(\)\|\|[\w$]+\|\|this\.window\.setTitleBarOverlay\([\w$]+\(\)\)",
        b"isDestroyed()||!0",
    ),
]
for pattern, repl in patches:
    matches = list(re.finditer(pattern, data))
    if len(matches) != 1:
        sys.exit(f"paper patch broke: {len(matches)} matches for {pattern!r}")
    m = matches[0]
    data = data[: m.start()] + repl.ljust(m.end() - m.start()) + data[m.end() :]
open(path, "wb").write(data)
