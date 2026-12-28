# Patches

Base: `https://github.com/mozilla-firefox/firefox`, branch `esr153`, commit
`7449844e030b0ccc15f06f4e708043eb1eceb073` (version 153.10.0, before the release).

This is a commit in the middle of the branch, not a release. More fixes, probably including
security fixes, landed after it. They are not in here.

`tools/apply-patches.sh` applies the directories below in this order, and the
files in each directory in name order. That is the order in which the changes were
made and tested. The AIX changes are in two directories because the later ones
were made on top of the JIT.

| Order | Directory | Files | Source |
|---|---|---|---|
| 1 | `patches/1-solaris-userland/` | 36 | Oracle solaris-userland, commit `a8bc67f4e6c5c89ead41ff03536bcac0caf9d861`, `components/desktop/firefox/patches/`, unchanged |
| 2 | `patches/2-aix/` | 68 | This project: the AIX port, except patch 63 and the one line of patch 47, see below |
| 3 | `patches/3-ppc64-jit/` | 7 | firefox-ppc64, branch `esr153-ppc64`, commit `38b469e4d1ecb19f074cc0346eb1b0cb92d8eb5b` |
| 4 | `patches/4-aix-jit-webgl/` | 36 | This project: the JIT on AIX, little-endian typed arrays, WebGL, protections and later fixes |
| – | `patches/deps/` | 4 | This project: patches for GTK 3 (1), libepoxy (1) and xorg-server (2). Not applied to Firefox; see BUILDING.md |
| – | [`../mesa/patches/`](../mesa) | 7 | This project: patches for Mesa. Not applied to Firefox either |

One of the seven JIT patches differs from its original: "Add PPC64BE JIT backend" leaves out
the changes to five files, because patches 3, 42 and 63 of `2-aix` already make them:
`config/recurse.mk`, `js/src/vm/StructuredClone.cpp`, `media/ffvpx/config_override.h`,
`media/ffvpx/libavutil/avconfig.h` and `media/libnestegg/src/nestegg.c`.

Patch 63 of `2-aix` is the `media/` part of that same commit of firefox-ppc64
(`b0841dd3c80cec58e655a85dbf0d817cc9e8a9fe`, by Trung Lê and the others it names).

## Licenses

- **Firefox** is under the MPL 2.0, see [LICENSE](LICENSE). Third-party code inside it keeps
  its own license. [licences/firefox-license.html](licences/firefox-license.html) is
  Mozilla's list of them, an unchanged copy of `toolkit/content/license.html`.
- **Other licenses.** Much of `js/src/wasm` and its tests, and abseil, are under the
  [Apache License 2.0](licences/Apache-2.0.txt). The Rust crates mtu, nss-rs, quinn-udp and
  libc are under the MIT license or the Apache License 2.0, at your option; two headers of
  KaRaMeL in NSS are under both. glslopt and libdrm are under the MIT license. `media/ffvpx`
  (FFmpeg) is under the [LGPL 2.1](licences/LGPL-2.1.txt) or later, and the header of ATK that
  patch 19 of `2-aix` changes is under the [LGPL 2](licences/LGPL-2.txt) or later.
  `build/autoconf/config.guess` is under the GPL 3 or later with the exception for Autoconf.
- **solaris-userland** is mostly under the CDDL, but its README says that
  "modifications to upstream projects are generally licensed under the same terms
  as the upstream project unless otherwise specified in the files providing the
  changes". None of the 36 patch files specifies anything else, so they follow the
  license of the Firefox files they change. Nothing else from that repository is
  included here.
- **firefox-ppc64** is a fork of Firefox under the same terms. The JIT source
  files that we checked have the MPL 2.0 header.
- **Red Hat**: the one-line change for GHASH in NSS (patch 47 of `2-aix`) is taken from the
  CentOS Stream patch `ppc64-specific-buildFailure-fix.patch`. The change for skcms (patch 48)
  follows `mozilla-bmo1504834-part1.patch`.
- **This project's changes** are under the license of the file they change. That also
  goes for `patches/deps/` and `../mesa`: GTK is under the LGPL, libepoxy and xorg-server are
  mostly under the MIT license (see [licences/](licences)), and the changed files of Mesa all are. New
  files are under the MPL 2.0, except `build/malloc0.c`, which is under the MIT license.
- **`ipc/chromium/src/third_party/libevent/aix/event2/event-config.h`**, which patch 25 of
  `2-aix` adds, is the generated file of libevent, adapted from the Linux version in
  Firefox. libevent is under the [BSD 3-clause license](licences/libevent.txt).

## List

Some messages say "not verified yet". They were written when the patch was made. The
set as a whole was built and tested later.

With all patches applied, `git rev-parse 'HEAD^{tree}'` gives
`1a08f54761574cbbc1a09847ab5508f04bb5c3e3`.

### 2-aix

1. Add initial AIX port
2. mozinfo: Recognize AIX
3. Build the big-endian ICU data before hashing it
4. byteorder: Don't cast [f64] to [u64] on AIX, where f64 is 4-byte aligned
5. Keep byte-sized bit-field structs byte-sized on AIX
6. Undefine AIX system macros that clash with identifiers
7. Use posix_madvise on AIX, like on Solaris
8. Don't name JS helper threads on AIX
9. Don't include <sys/syscall.h> on AIX, which doesn't have it
10. Wrap <system_error> on AIX
11. Don't pass --noexecstack to the AIX assembler
12. Embed the ICU data without .incbin on AIX
13. Do not use LTO for Rust code on AIX
14. Link the JS library with libbsd on AIX
15. Allocate the JS heap within 47 bits on AIX
16. Fix the default for --enable-audio-backends on AIX
17. Accept pointers to shared library data as private values on AIX
18. Build NSPR on AIX
19. Fix the first AIX compile errors in XPCOM and the bundled ATK headers
20. Keep more bit-field structs compact on AIX
21. Undefine more AIX system macros that clash with identifiers
22. ANGLE: Support AIX as a POSIX platform
23. Handle that ENOTEMPTY is EEXIST on AIX, and that <sys/dir.h> defines STAT
24. Port the IPC code and nsZipArchive to AIX
25. Add a libevent configuration for AIX
26. Rename the static sync() functions of libaom and libvpx
27. Make va_list available in libpng on AIX
28. Wrap <filesystem> on AIX
29. Don't add an ELF note with the build ID on AIX
30. Link SQLite with libm on AIX
31. Build mozglue as a shared library on AIX
32. Provide a minimal getopt_long() for the GPU probe utilities on AIX
33. Include <sys/ioctl.h> instead of <sys/ioccom.h> in the DRM headers on AIX
34. Port the glslopt crate to AIX
35. libc: Define in6_pktinfo on AIX
36. quinn-udp: Support AIX
37. mtu: Treat AIX as an unsupported platform
38. Never return null for allocations of 0 bytes on AIX
39. Work around that pow(-Infinity, y) returns NaN on AIX
40. glslopt: Include <unistd.h> in os_misc.c on AIX
41. Keep protobuf's MapTypeCard compact on AIX, too
42. Write the structured clone transfer map in little endian everywhere
43. Link NSPR with libodm and libcfg on AIX
44. Don't record build paths of shared libraries on AIX
45. xsimd: Don't include <endian.h> on AIX, which doesn't have it
46. Don't use pipe2() on AIX, which doesn't have it
47. NSS: Use the generic GHASH on big-endian ppc64
48. skcms: Read ICC profiles correctly on big-endian machines
49. Convert the file times of struct stat on AIX
50. Don't include <getopt.h> in DMABufSurface.cpp on AIX
51. glslopt: Avoid the int64 type of the AIX headers
52. Generate export files for the NSS libraries on AIX
53. Use nsCRT::strcasestr() in GfxInfo.cpp on AIX
54. protobuf: Don't allow weak descriptor messages on AIX
55. Find the dependent libraries of libxul on AIX
56. Find the path of the executable from argv[0] on AIX
57. Call getargs() from mozglue on AIX
58. NSS: Fix htole64() of the generic big-endian code in HACL
59. SQLite: Don't sync directories on AIX
60. Implement TimeStamp::ComputeProcessUptime() on AIX
61. Avoid a deadlock when the profiler looks up the download directory on AIX
62. Keep the byte order of libyuv output where the host order is BGRA
63. Tell ffvpx and nestegg that AIX is big endian
64. Decode audio and video in the RDD and utility processes on AIX
65. Return the real end of the stack from GetNativeStackBase on AIX
66. Get the physical memory size with sysconf on AIX
67. Report the AIX version as version.release
68. Add process information for AIX

### 3-ppc64-jit

1. Probe the PowerPC target baseline for AltiVec, VSX and POWER8 crypto
2. Add PPC64LE JIT backend
3. Add PPC64BE JIT backend
4. Add POWERPC 970 (Apple G4/G5) JIT support
5. Keep BytecodeEmitter::emitTree a thin dispatcher under LTO and PGO
6. Add a VSX path for the SIMD string search helpers on PowerPC
7. Generalise the SIMD string search helpers to AltiVec for the PowerPC 970

### 4-aix-jit-webgl

1. Port the PPC64 JIT to AIX
2. Fix problems that tests found in the AIX port of the PPC64 JIT
3. Test calls from JIT code with many stack arguments
4. Don't pass small classes by value from JIT code
5. Encode images with the right colours in imgTools on big-endian machines
6. Shorten branches and calls to labels in the PPC64 JIT
7. Store typed array elements in little-endian order on big-endian hosts
8. Convert typed array elements to host byte order in DOM code
9. Use the format of the destination in putImageData()
10. Write the byte order of Cairo targets in putImageData()
11. Keep the picture of a canvas buffer on big-endian machines
12. Blend animation frames with the right alpha on big-endian machines
13. Keep input methods out of password fields on AIX
14. Use Mesa's software renderer through EGL for WebGL on AIX
15. Handle little-endian WebGL data on big-endian hosts
16. Use the compiler's macro for the byte order in the WebGL changes
17. Allow WebGL on AIX without the graphics probe
18. Limit the threads of the software renderer for WebGL on AIX
19. Never return null for fallible new of 0 bytes on AIX
20. Do not limit AIX to 50 sockets
21. Read the byte order of Cairo surfaces in getImageData()
22. Remove spare instructions from the PPC64 JIT's code
23. Let debug builds of the PPC64 JIT compile on AIX
24. Expect little-endian typed array data in jsapi-tests
25. Store whole addresses in the GC's debug memory tracker on AIX
26. Keep pools out of wasm prologues and epilogues on PPC64
27. Use the stack protector on AIX when hardening is enabled
28. Run page processes without the user's permissions on AIX
29. Find BinaryPath.h for the page box code
30. Swap bytes in the remote command line server on big-endian
31. Set LIBPATH again in the page box helper on AIX
32. Copy canvas snapshots, because the buffer can be freed before them
33. Return host ARGB from gfxUtils::GetImageBuffer on big-endian hosts
34. Accept A8R8G8B8 surfaces as a source of WebGL textures
35. Do not write 32-bit GL results into 64-bit variables
36. Swap WebGL indices only if they have more than one byte
