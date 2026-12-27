# Patches for web browsers on AIX

Patches and instructions for building current web browsers from source on 64-bit IBM AIX
7.3 (POWER, big-endian). There are two here: Firefox 153 ESR and Chromium 146.

This is part of a personal project to port modern software to AIX, using AI. The full list is at [porting-to-aix-with-ai](https://github.com/okajimamas/porting-to-aix-with-ai).

This is an independent project. It is not affiliated with, endorsed by or supported by
Mozilla, Google, IBM, Oracle or Red Hat. "Firefox" and "Mozilla" are trademarks of the Mozilla
Foundation, "Chromium" of Google, AIX of IBM. The names are used only to say what the
patches are for. This repository has no binaries.

## Why this exists

I like AIX, and it made me sad that there is not a single supported web browser for it. So I decided to see modern software running on AIX, using AI.

This is an experimental project, not a polished or production-ready port, and it has only been tested lightly. If you use AIX, I hope it saves you some time.

## What is here

**Browsers**

- [firefox/](firefox): Firefox 153 ESR: patches, build scripts, instructions
- [chromium/](chromium): Chromium 146: patches, instructions

**Shared component**

- [mesa/](mesa): patches for Mesa 25.0.7, the library that both browsers use to draw WebGL on
  the CPU (optional in Chromium)

**This is an experiment.** The usual sandboxes of Firefox and Chromium are not available in
these ports, and each browser is made from one fixed state of the source that doesn't get
security fixes. Read "Security" in [firefox/README.md](firefox/README.md) or
[chromium/README.md](chromium/README.md) before you build one.

## Credits

Firefox is the work of Mozilla and thousands of contributors, Chromium of the Chromium
authors, Mesa of the Mesa developers. Some of the Firefox patches are other people's work too,
and Chromium needs the patches of [chromium_be](https://github.com/zeldin/chromium_be), which
are not included. [firefox/README.md](firefox/README.md) and
[chromium/README.md](chromium/README.md) name everyone. We thank them all. If something breaks
here, it is our fault, not theirs: please report it here and not to them.

## How this was made

The AIX changes, the build scripts and these documents were written by Claude Code,
Anthropic's AI coding tool. okajimamas directed the work and tried the results on real
machines. The patches of others, listed under Credits in the folders, were not written
by this project.

## License

Each patch is under the license of the file it changes. For Firefox that is mostly the
Mozilla Public License 2.0, see [firefox/LICENSE](firefox/LICENSE) and
[firefox/PATCHES.md](firefox/PATCHES.md), for Chromium mostly the BSD 3-clause license, see
[chromium/README.md](chromium/README.md), and for Mesa the MIT license,
see [mesa/LICENSE](mesa/LICENSE). The license texts are in the folders.
