#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 okajimamas
"""Applies the patches of this repository and the chromium_be ones to a Chromium source.

  python3 tools/apply-patches.py SOURCE CHROMIUM_BE

SOURCE       the unpacked chromium-146.0.7680.177, unchanged
CHROMIUM_BE  a checkout of https://github.com/zeldin/chromium_be

ORDER.txt gives the order. The program stops at the first patch that does not apply; unpack
the source again before the next attempt.
"""
import os, re, shutil, subprocess, sys

FOLDER = "chromium-146.0.7680.177"


def files(patch):
    """The files a patch changes, and whether each one is new."""
    out = {}
    for part in re.split(rb"(?m)^(?=diff --git )", patch)[1:]:
        name = re.match(rb"diff --git a/(\S+) b/", part).group(1).decode()
        out[name] = b"\nnew file mode " in part.split(b"\n@@", 1)[0]
    return out


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    repo = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    source, be = (os.path.abspath(x) for x in sys.argv[1:])
    if not os.path.isfile(os.path.join(source, "chrome", "VERSION")):
        sys.exit("%s is not a Chromium source." % source)
    done = os.path.join(source, ".aix-patches-applied")
    if os.path.exists(done):
        sys.exit("The patches are already in %s." % source)
    # Without this, git would ignore the patches if the source lies inside another repository.
    env = dict(os.environ, GIT_CEILING_DIRECTORIES=os.path.dirname(source))
    env.pop("GIT_DIR", None)
    split, count = {}, 0
    with open(os.path.join(repo, "ORDER.txt"), encoding="utf-8") as f:
        rows = [x.rstrip("\n").split("\t") for x in f if x.strip() and not x.startswith("#")]
    for where, origin, name, _ in rows:
        args = ["git", "apply", "-p1", "--whitespace=nowarn"]
        if origin == "ours":
            with open(os.path.join(repo, "patches", name), "rb") as f:
                patch = f.read()
            args.append("--directory=" + where)
        else:
            # NAME#N is the Nth patch in the file NAME of chromium_be. Its paths start at the top.
            name, number = name.split("#")
            if name not in split:
                with open(os.path.join(be, FOLDER, name), "rb") as f:
                    split[name] = re.split(rb"(?m)^(?=From [0-9a-f]{40} )", f.read())[1:]
            patch = split[name][int(number) - 1]
            name += "#" + number
            # Some change files that the "lite" source does not have.
            for file, new in files(patch).items():
                if not new and not os.path.exists(os.path.join(source, file)):
                    print("  not in this source:", file)
                    args.append("--exclude=" + file)
        r = subprocess.run(args, input=patch, cwd=source, env=env)
        if r.returncode:
            sys.exit("%s does not apply in %s." % (name, where))
        count += 1
    shutil.copytree(os.path.join(repo, "aix"), os.path.join(source, "aix"), dirs_exist_ok=True)
    open(done, "w").close()
    print("%d patches applied." % count)


if __name__ == "__main__":
    main()
