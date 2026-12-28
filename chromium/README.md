# Patches for Chromium on AIX

Patches and build notes for Chromium 146.0.7680.177 on 64-bit IBM AIX 7.3 (POWER,
big-endian). The result is the browser with tabs, in an X11 window.

The base is one old release, with **none of the security fixes that came after it**. This is
an experiment: don't use it for anything important.

The page [one folder up](../README.md) says what this project is and why it exists.
"Chromium" is a trademark of Google and is used here only to say what the patches apply to.

## Credits

Chromium is the work of the Chromium authors, and of the many projects it contains, such
as V8, Skia, Blink, BoringSSL and FFmpeg. We thank them all.

The browser needs 70 patches from
[chromium_be](https://github.com/zeldin/chromium_be), which make Chromium work on
big-endian machines. They were written by Marcus Comstedt, two of them by Jonathan
Albrecht. **They are not included here**: you download them from there, and
[ORDER.txt](ORDER.txt) says where each one belongs. This port builds on that work.

Two of the patches here build on work of others:

- `v8/0001`: the change to `MemCopyAndSwitchEndianness` is a
  [later V8 commit](https://chromium-review.googlesource.com/c/v8/v8/+/7601332) by Milad
  Farazmand.
- `third_party-skia/0002`: chromium_be adds two color types. We wrote the code that reads
  them in `getColor4f` ourselves; the order of their channels comes from chromium_be's
  comments.

Some of our patches change places that chromium_be changed before. Their context lines, which
`patch` needs to find the place, show a few lines of chromium_be.

Only the differences needed for AIX are here. If something breaks with these patches, it
is our fault, not theirs: please report it here and not to them.

## How this was made

The patches, scripts and documents were written by Claude Code, Anthropic's AI coding
tool, except for the parts named under Credits. okajimamas directed the work.

## What is here

| Path | Contents |
|---|---|
| [BUILDING.md](BUILDING.md) | how the browser was built |
| `patches/` | 357 patches, one folder for each folder of the source; `/` is written as `-` |
| [ORDER.txt](ORDER.txt) | the order of the patches, together with those of chromium_be |
| `tools/apply-patches.py` | applies all of them |
| `args-chrome.gn` | the build settings |
| `aix/` | build targets for the tests |
| `gn/` | a patch for GN, the tool that prepares the build |
| `licences/` | the licences of the parts that the patches change, unchanged |

`patches/third_party-ffmpeg/0001` adds a configuration made from Chromium's own one for
`linux-noasm/x64`, which FFmpeg's `configure` generated. FFmpeg is under the LGPL 2.1 or later.

## What was tested

On AIX 7300-04-02 on POWER11, displayed through VNC, these work: tabs, bookmarks, history
and settings, downloads, a file dialog of our own, the PDF viewer, saving as PDF, HTTPS
with warnings for wrong certificates, JavaScript with all compilers of V8, WebAssembly, and
video in VP8, VP9 and AV1, and AVIF images. Octane 2.0 runs to the end. Of the WebGL
conformance tests, 961 of 966 pages passed for WebGL 1 and 2,052 of 2,066 for WebGL 2.

## What doesn't work

- The sandbox, which is not ported yet, see below.
- Sound, WebGPU and everything else that needs a GPU. Pages are drawn on the CPU.
- WebGL without Mesa. With Mesa's library beside the program it works, drawn on the CPU, see
  [BUILDING.md](BUILDING.md), section 6.
- H.264 and AAC, which are not in the build.
- YouTube usually stops after about a minute.
- Input methods, except Japanese input with Mozc if `/opt/mozc/mozc_emacs_helper` is
  installed. It is not part of this repository.
- Opening a downloaded file with another program, and making a folder in the file dialog.
- Crash reports, Bluetooth and desktop notifications.

## Security

**The usual Chromium sandbox is not available in this port.** Chromium's sandbox is written
for each system with that system's own mechanisms, and this port doesn't have a version for
AIX yet. The browser runs without one, so a bug that a web page can exploit gives access to
everything the user of the browser can reach. Start it as a separate user without rights,
never as root, and only for sites you trust.

WebGL is on when Mesa's library lies beside the program. It gives a hostile page more to
attack, because Mesa compiles code that comes from the page. `--disable-3d-apis` turns it off.

If Mozc is installed, private windows use one of their own, with a temporary folder that is
deleted when the last private window is closed. After a crash the folder stays until the next
start. Password fields are kept away from Mozc.

There is no safe store for passwords, and cookies are only weakly protected on disk.
Automatic updates of parts such as the list of revoked certificates are turned off.

Chromium gets security fixes about every week. These patches belong to one old version,
and nobody promises to update them.

## Licence

Each patch is under the licence of the project it changes. For Chromium itself that is
the [BSD 3-clause licence](https://chromium.googlesource.com/chromium/src/+/146.0.7680.177/LICENSE);
V8 and the folders in `third_party` have their own licence files. [licences/](licences) has
copies for the folders that the patches change. Two files in Blink, `image_decoder.cc` and
`string_impl.cc`, are under the [LGPL 2](licences/blink-renderer-core-LICENSE-LGPL-2.txt) or
later.

The files outside `patches/`, `gn/`, `licences/` and `aix/` are under the
[MIT License](LICENSE). `aix/` is under the licence of Chromium; its `quic/run_all.cc` is a
shortened copy of Chromium's `net/test/run_all_unittests.cc`.

If you pass on what you build, you must follow the licences of all parts it contains.
`chrome://credits` in the browser lists them.
