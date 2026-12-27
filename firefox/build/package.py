"""Collect the browser and everything it needs in one directory that can be moved.

Usage: package.py <program name> <directory made by "mach package"> <new directory>
Reads WORK, DEPS, LIBCXX and FONTS from the environment (see env.sh).

The libraries are found by reading the import tables of the 64-bit XCOFF files.
Only the copies are changed: directories of the build machine are removed from their
import tables, so that LIBPATH, which the start script sets, decides what is loaded.
"""
import glob, os, shutil, struct, subprocess, sys, tempfile

TOOLBOX = "/opt/freeware"
SYSTEM = "/usr/lib"
MAGIC = b"\x01\xf7"  # 64-bit XCOFF
STYP_LOADER = 0x1000
AR = "/usr/bin/ar"


def is_xcoff(path):
    with open(path, "rb") as f:
        return f.read(2) == MAGIC


class Imports:
    """The import file table: a library path, then (directory, file, member) entries."""

    def __init__(self, path):
        self.path = path
        with open(path, "rb") as f:
            self.data = bytearray(f.read())
        self.parts = None
        b = self.data
        if b[:2] != MAGIC:
            return
        (sections,) = struct.unpack(">H", b[2:4])
        (opthdr,) = struct.unpack(">H", b[16:18])
        for i in range(sections):
            s = 24 + opthdr + 72 * i
            (ptr,) = struct.unpack(">Q", b[s + 32 : s + 40])
            (flags,) = struct.unpack(">I", b[s + 64 : s + 68])
            if flags & 0xFFFF == STYP_LOADER:
                break
        else:
            return
        self.header = ptr
        self.size, count = struct.unpack(">II", b[ptr + 12 : ptr + 20])
        self.start = ptr + struct.unpack(">Q", b[ptr + 24 : ptr + 32])[0]
        raw = bytes(b[self.start : self.start + self.size])
        self.parts = raw.split(b"\0")[: count * 3]
        if len(self.parts) != count * 3:
            sys.exit(f"{path}: can't read the import table")

    def files(self):
        p = self.parts or []
        return [(p[i + 1].decode(), p[i + 2].decode()) for i in range(3, len(p), 3)]

    def clean(self, build_dirs):
        """Remove the directories of the build machine. The table never grows."""
        if not self.parts:
            return
        new = list(self.parts)
        for i in range(3, len(new), 3):
            if new[i].startswith(build_dirs):
                new[i] = b""
        for path in (b"/usr/lib:/lib", b"/usr/lib"):
            table = b"\0".join([path] + new[1:]) + b"\0"
            if len(table) <= self.size:
                break
        else:
            sys.exit(f"{self.path}: no room for the library path")
        if table == b"\0".join(self.parts) + b"\0":
            return
        b = self.data
        b[self.start : self.start + self.size] = table.ljust(self.size, b"\0")
        b[self.header + 12 : self.header + 16] = struct.pack(">I", len(table))
        with open(self.path, "r+b") as f:
            f.write(b)


class Collector:
    def __init__(self, dirs, tmp):
        self.dirs = dirs
        self.tmp = tmp
        self.members = {}
        self.found = {}  # (file, member) -> (source file, unpacked copy)
        self.missing = []

    def member_list(self, path):
        if path not in self.members:
            out = subprocess.run(
                [AR, "-X64", "t", path], capture_output=True, text=True
            ).stdout
            self.members[path] = set(out.split())
        return self.members[path]

    def find(self, name, member):
        for d in self.dirs:
            path = os.path.join(d, name)
            if not os.path.exists(path):
                continue
            if member:
                if member in self.member_list(path):
                    return path
            elif is_xcoff(path):
                return path
        return None

    def unpack(self, path, member):
        if not member:
            return path
        d = tempfile.mkdtemp(dir=self.tmp)
        subprocess.run([AR, "-X64", "x", path, member], check=True, cwd=d)
        return os.path.join(d, member)

    def walk(self, roots):
        todo = list(roots)
        while todo:
            path = todo.pop()
            for name, member in Imports(path).files():
                if (name, member) in self.found or not name.startswith("lib"):
                    continue  # "unix", "." and ".." are the kernel and the program
                source = self.find(name, member)
                if source is None:
                    self.missing.append(f"{os.path.basename(path)}: {name}({member})")
                    continue
                if source.startswith(SYSTEM + "/"):
                    self.found[name, member] = (source, None)
                    continue
                copy = self.unpack(source, member)
                self.found[name, member] = (source, copy)
                todo.append(copy)


def copy_if(source, target):
    if os.path.isdir(source):
        shutil.copytree(source, target, dirs_exist_ok=True)
    elif os.path.exists(source):
        os.makedirs(os.path.dirname(target), exist_ok=True)
        shutil.copyfile(source, target)
    else:
        print(f"not found, left out: {source}")


def add_pixbuf_loaders(out, tmp, collector):
    """Copy the image loaders and their list. @T@ is replaced by the start script."""
    lines = []
    for cache in glob.glob(f"{TOOLBOX}/lib64/gdk-pixbuf-2.0/*/loaders.cache"):
        with open(cache) as f:
            for block in f.read().split("\n\n"):
                rows = [r for r in block.splitlines() if r and not r.startswith("#")]
                if not rows:
                    continue
                source = rows[0].strip().strip('"')
                if not os.path.exists(source) or not is_xcoff(source):
                    continue
                name = os.path.basename(source)
                os.makedirs(f"{out}/lib/loaders", exist_ok=True)
                shutil.copyfile(source, f"{out}/lib/loaders/{name}")
                rows[0] = f'"@T@/lib/loaders/{name}"'
                lines += rows + [""]
                collector.walk([source])
    with open(f"{out}/etc/gdk-pixbuf.loaders", "w") as f:
        f.write("\n".join(lines) + "\n")


FONTS_CONF = """<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "fonts.dtd">
<fontconfig>
  <dir>@T@/share/fonts</dir>
  <dir>~/.fonts</dir>
  <cachedir prefix="xdg">fontconfig</cachedir>
  <alias><family>serif</family><prefer><family>DejaVu Serif</family></prefer></alias>
  <alias><family>sans-serif</family><prefer><family>DejaVu Sans</family></prefer></alias>
  <alias><family>monospace</family><prefer><family>DejaVu Sans Mono</family></prefer></alias>
</fontconfig>
"""


def main():
    app, staged, out = sys.argv[1:]
    work, deps, libcxx = (os.environ[k] for k in ("WORK", "DEPS", "LIBCXX"))
    if os.path.exists(out):
        sys.exit(f"{out} exists")
    if not os.path.isdir(staged):
        sys.exit(f'{staged} doesn\'t exist; run "mach package" first')
    here = os.path.dirname(os.path.abspath(__file__))
    tmp = tempfile.mkdtemp()
    build_dirs = tuple(
        d.rstrip("/").encode()
        for d in (work, deps, libcxx, os.environ.get("LLVM", work), TOOLBOX)
    )

    for d in ("bin", "lib", "etc", "share/fonts"):
        os.makedirs(f"{out}/{d}")
    shutil.copytree(staged, f"{out}/{app}", symlinks=False)

    # Libraries. Those of the browser itself stay in its own directory.
    programs = [
        os.path.join(d, f)
        for d, _, files in os.walk(f"{out}/{app}")
        for f in files
        if is_xcoff(os.path.join(d, f))
    ]
    c = Collector(
        [
            f"{out}/{app}",
            f"{libcxx}/lib",
            f"{deps}/lib",
            f"{TOOLBOX}/lib/pthread/ppc64",
            f"{TOOLBOX}/lib64",
            f"{TOOLBOX}/lib",
            SYSTEM,
        ],
        tmp,
    )
    mesa = f"{deps}/lib/libEGL.so.1"  # opened by name at run time, for WebGL
    if os.path.exists(mesa):
        shutil.copyfile(mesa, f"{out}/lib/libEGL.so.1")
        os.symlink("libEGL.so.1", f"{out}/lib/libGLESv2.so.2")
        programs.append(mesa)
    else:
        print("no Mesa: WebGL will not work")
    c.walk(programs)
    add_pixbuf_loaders(out, tmp, c)
    if c.missing:
        sys.exit("libraries not found:\n  " + "\n  ".join(sorted(set(c.missing))))

    archives = {}
    sources = {}
    for (name, member), (source, copy) in sorted(c.found.items()):
        if copy is None or source.startswith(f"{out}/"):
            continue
        sources.setdefault(source, []).append(member)
        if member:
            Imports(copy).clean(build_dirs)
            archives.setdefault(name, []).append(copy)
        else:
            shutil.copyfile(source, f"{out}/lib/{name}")
    for name, copies in archives.items():
        subprocess.run([AR, "-X64", "-rc", f"{out}/lib/{name}"] + copies, check=True)
    for d, _, files in os.walk(out):
        for f in files:
            path = os.path.join(d, f)
            if not os.path.islink(path) and is_xcoff(path):
                Imports(path).clean(build_dirs)

    # Where each library came from. You need this list for the licenses.
    with open(f"{out}/LIBRARIES.txt", "w") as f:
        for source, members in sorted(sources.items()):
            package = ""
            if source.startswith(TOOLBOX):
                q = ["rpm", "-qf", "--qf", "%{NAME}-%{VERSION} (%{LICENSE})", source]
                package = subprocess.run(q, capture_output=True, text=True).stdout
            f.write(f"{os.path.basename(source)} {' '.join(members)}\t{package}\n")

    # Data files
    schemas = "share/glib-2.0/schemas/gschemas.compiled"
    copy_if(f"{deps}/{schemas}", f"{out}/{schemas}")
    copy_if(f"{deps}/share/X11/locale", f"{out}/share/X11/locale")
    copy_if(f"{deps}/share/X11/XErrorDB", f"{out}/share/X11/XErrorDB")
    copy_if(f"{TOOLBOX}/share/mime/mime.cache", f"{out}/share/mime/mime.cache")
    for mo in glob.glob(f"{deps}/share/locale/*/LC_MESSAGES/gtk30.mo"):
        copy_if(mo, out + mo[len(deps.rstrip("/")) :])
    fonts = glob.glob(f"{TOOLBOX}/share/fonts/**/DejaVuS*.ttf", recursive=True)
    if not fonts:
        print("no DejaVu fonts found")
    for font in fonts:
        shutil.copy(font, f"{out}/share/fonts")
    if os.environ.get("FONTS"):
        shutil.copytree(os.environ["FONTS"], f"{out}/share/fonts/extra")
    with open(f"{out}/etc/fonts.conf", "w") as f:
        f.write(FONTS_CONF)

    with open(f"{here}/launcher.in") as f:
        launcher = f.read().replace("@APP@", app)
    with open(f"{out}/bin/{app}", "w") as f:
        f.write(launcher)

    for d, _, files in os.walk(out):
        os.chmod(d, 0o755)
        for f in files:
            path = os.path.join(d, f)
            if os.path.islink(path):
                continue
            run = d == f"{out}/bin" or is_xcoff(path) or os.stat(path).st_mode & 0o111
            os.chmod(path, 0o755 if run else 0o644)
    shutil.rmtree(tmp)
    print(f"{len(sources)} libraries copied to {out}/lib")


if __name__ == "__main__":
    main()
