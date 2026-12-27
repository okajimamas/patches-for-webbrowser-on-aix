# Patches for Firefox ESR on AIX

Patches and instructions for building Mozilla Firefox 153 ESR from source on
64-bit IBM AIX 7.3 (`powerpc64-ibm-aix`, big-endian).

The base is a commit from before the release of 153.10.0, with **none of the security
fixes that came after it**. This is an experiment: don't use it for anything important.

The page [one folder up](../README.md) says what this project is and why it exists.
"Firefox" and "Mozilla" are trademarks of the Mozilla Foundation and are used here only to
say what the patches apply to.

## Credits

Firefox is the work of Mozilla and thousands of contributors, and we thank them.
This folder holds only the changes needed to build and run it on AIX. If
something breaks here, it is our fault, not theirs: please report it here and not
to the projects below.

Some of the patches are other people's work. They keep their authors' names:

- Oracle wrote the patches in `patches/1-solaris-userland`, taken from
  [solaris-userland](https://github.com/oracle/solaris-userland). Their big-endian
  graphics work is what makes the screen come out right.
- Trung Lê, Cameron Kaiser, Justin Hibbits and everyone named in the patch headers
  wrote the PPC64 JIT, taken from
  [firefox-ppc64](https://github.com/runlevel5/firefox-ppc64). Patch 63 in `patches/2-aix`
  comes from there too.
- Red Hat and the CentOS Stream maintainers: their
  [s390x and ppc64 patches](https://gitlab.com/redhat/centos-stream/rpms/firefox)
  gave us one line (patch 47 in `patches/2-aix`) and showed the way for another fix (patch 48).

## How this was made

The AIX changes, the build scripts and these documents were written by Claude Code,
Anthropic's AI coding tool. okajimamas directed the work and tried the results on
real machines. The patches listed under Credits were not written by this
project.

## What was tested

On AIX 7300-04-02 on POWER11, displayed through VNC, these work: browsing over HTTPS,
the usual image formats, video in VP8, VP9 and AV1, JavaScript and
WebAssembly with the JIT, and WebGL 2 drawn on the CPU. About 65 web sites were opened as a
test. Mozilla's `jit_test` passes on this version: 14,058 runs without options and 60,148
with `--jitflags=all`. The tests with very large arrays were run only without options.

Speedometer 3.1 runs to the end, with the JIT and without it.

## What doesn't work

- Sound. There is no audio backend for AIX.
- H.264 and AAC. They need an external ffmpeg.
- WebRTC. It is turned off in the build.
- Starting with `XPG_SUS_ENV=ON` in the environment. The JavaScript heap
  depends on the default behaviour of `mmap` with `MAP_FIXED`.
- The browser tells web sites that it runs on Linux x86_64. That is upstream
  behaviour, and we left it alone.
- Some pages never finish loading, and some colour tests fail now and then.

## Security

**The usual Firefox sandbox is not available in this port.** Firefox's process sandbox is
written for Windows, macOS, Linux and OpenBSD, each with that system's own mechanisms, and
there is no version of it for AIX. The WebAssembly isolation of some libraries is off too,
which is Mozilla's default on big-endian machines. What there is instead:

- **Compiler protections.** `--enable-hardening` turns on the stack protector and checks
  in libc++. `_FORTIFY_SOURCE` and the protection against stack clashes have no effect on
  AIX.
- **Page isolation, if root sets it up.** A small helper, installed setuid root, starts
  each page process with a user number of its own. Such a process can't read your files
  or touch other processes. It sees only the system libraries and `/opt`, read-only. It
  can still use the network. Pages opened from `file:` are not isolated. Without the
  setup the browser runs, but a bug that a web page can exploit may give access to
  everything your account can reach. See [BUILDING.md](BUILDING.md), section 10.

The helper is a setuid program that nobody outside this project has reviewed. Read
`ipc/glue/aix/pagebox.c` before you install it. Run the browser as an unprivileged user,
never as root.

**The browser has known, unfixed security holes.** The patches apply to one commit on the
way to 153.10.0. Fixes that Mozilla made after it, probably including security fixes, are
missing, and nobody promises to update the patches. Firefox ESR gets security fixes about
every four weeks. Open only sites you trust, and don't log in anywhere important.

## Building

See [BUILDING.md](BUILDING.md). [PATCHES.md](PATCHES.md) lists the patches, their
order and where each one comes from.

## License

Mozilla Public License 2.0, see [LICENSE](LICENSE), except where a patch changes
a file that has another license, and except `build/malloc0.c`, which is under the MIT
license. [PATCHES.md](PATCHES.md) has the details, and [licences/](licences) the texts of the
other licenses.
