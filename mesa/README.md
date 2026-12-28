# Patches for Mesa on AIX

Eight patches for [Mesa](https://www.mesa3d.org/) 25.0.7. They build its software renderer,
llvmpipe, with EGL and OpenGL ES on AIX, and correct it for big-endian machines. The
browsers use it to draw WebGL on the CPU.

| Patch | What it does |
|---|---|
| 0001 | builds llvmpipe and OSMesa on AIX; LLVM produces ELFv1 code in memory |
| 0002 | builds EGL without a window system |
| 0003 | adds the variable `GALLIVM_VERIFY`, which checks the generated LLVM code |
| 0004 | with `MESA_LITTLE_ENDIAN_DATA=1`, reads buffers of the application as little-endian |
| 0005 | corrects the colors of S3TC and RGTC textures on big-endian machines |
| 0006 | the same for ASTC textures |
| 0007 | corrects shader constants of 1, 8 and 16 bits on big-endian machines |
| 0008 | uses the right data when only a part of a picture is sent to a texture |

Apply them in this order to the source from
<https://archive.mesa3d.org/mesa-25.0.7.tar.xz>:

    for p in /path/to/mesa/patches/*.patch; do patch -p1 < "$p"; done

[09-build-mesa.sh](../firefox/build/09-build-mesa.sh) and
[10-link-mesa.sh](../firefox/build/10-link-mesa.sh) do that and build one shared library.

Mesa compiles the shaders of web pages to machine code. Without a sandbox, a mistake in it
can give a page access to the browser's process.

Mesa is the work of the Mesa developers. The patches were written by Claude Code, Anthropic's
AI coding tool; okajimamas directed the work. If something breaks with them, please report it
here and not to Mesa. They are under the MIT license, like all the files they
change, see [LICENSE](LICENSE).
