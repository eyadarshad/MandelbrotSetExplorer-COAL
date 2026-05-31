<p align="center">
  <img src="https://img.shields.io/badge/Assembly-x86--32-blue?style=for-the-badge&logo=assemblyscript" alt="Assembly x86-32"/>
  <img src="https://img.shields.io/badge/FPU-x87-orange?style=for-the-badge" alt="x87 FPU"/>
  <img src="https://img.shields.io/badge/Library-Irvine32-green?style=for-the-badge" alt="Irvine32"/>
  <img src="https://img.shields.io/badge/OS-Windows-0078D6?style=for-the-badge&logo=windows" alt="Windows"/>
</p>

#  Mandelbrot Set Explorer

> **An interactive, real-time fractal renderer built entirely in x86 Assembly.**

Explore the infinite complexity of the **Mandelbrot Set** and the **Burning Ship** fractal — rendered directly in the Windows console using colored block characters and x87 FPU floating-point arithmetic.

---

##  Features

| Feature | Details |
|---------|---------|
|  **Two Fractals** | Mandelbrot Set (`z = z² + c`) and Burning Ship (`z = (\|Re\| + i\|Im\|)² + c`) — toggle with `F` |
|  **4 Color Palettes** | Ocean, Fire, Cool, Electric — switch instantly with `1-4` |
|  **Infinite Zoom** | Zoom into fractal structures with auto-scaling iteration depth |
|  **Pan & Navigate** | Arrow keys to explore the complex plane |
|  **Custom Coordinates** | Jump to any coordinate by entering values manually |
|  **Optimized Rendering** | Y-coordinate computed once per row, not per pixel |
|  **118×28 Resolution** | 3,304 colored "pixels" in a standard console window |

---

##  The Math

The Mandelbrot set is defined by iterating `z = z² + c` for each point `c` on the complex plane:

```
Starting with z = 0:

  zr_new = zr² - zi² + cx        (real part)
  zi_new = 2 · zr · zi + cy      (imaginary part)

  If zr² + zi² > 4.0 → escaped → color by iteration count
  If max iterations reached → in the set → black
```

The **Burning Ship** uses the same formula but takes `|zr|` and `|zi|` before squaring — just two `fabs` instructions change the entire shape.

---

##  Controls

| Key | Action |
|:---:|--------|
| `↑` `↓` `←` `→` | Pan the view |
| `+` / `-` | Zoom in / out (auto-adjusts detail) |
| `1` `2` `3` `4` | Switch color palette |
| `I` / `O` | Increase / Decrease iteration depth |
| `F` | Toggle fractal (Mandelbrot ↔ Burning Ship) |
| `R` | Reset to default view |
| `ESC` | Return to menu |

---

##  Getting Started

### Prerequisites

- **Windows OS**
- **SASM IDE** (recommended) or **MASM** assembler with the **Irvine32** library

### Run with SASM (Easiest)

1. Open `mandelbrot.asm` in SASM
2. Click **Build** → **Run**
3. Select option `1` from the menu

### Run with Command Line

```bash
ml /c /coff mandelbrot.asm
link /SUBSYSTEM:CONSOLE mandelbrot.obj Irvine32.lib kernel32.lib user32.lib
mandelbrot.exe
```

---

##  Project Structure

```
COAL-PROJECT/
├── mandelbrot.asm              # Clean source code
├── mandelbrot_commented.asm    # Same code with line-by-line comments
└── README.md
```

---

##  Architecture

```
┌──────────────────────────────────────────────┐
│  main (Menu System)                          │
│  ├── 1. Start Explorer → renderLoop          │
│  │   ├── RenderMandelbrot()  (FPU math)      │
│  │   ├── DrawScreen()  (colored blocks)      │
│  │   └── HandleInput()  (keyboard control)   │
│  ├── 2. Enter Coordinates                    │
│  ├── 3. Help / Controls                      │
│  └── 4. Exit                                 │
└──────────────────────────────────────────────┘
```

| Procedure | Responsibility |
|-----------|----------------|
| `RenderMandelbrot` | Maps 118×28 cells to complex coordinates, runs the iteration loop using FPU, stores color indices in a screen buffer |
| `DrawScreen` | Reads the buffer, looks up colors via the active palette, prints `█` (ASCII 219) with the appropriate foreground color |
| `HandleInput` | Reads keyboard input, updates center coordinates, zoom, palette, fractal type, or iteration count |

---

##  Technical Details

| Spec | Value |
|------|-------|
| **Resolution** | 118 × 28 characters (3,304 cells) |
| **Max Iterations** | 150 base (auto-scales ±25 per zoom) |
| **Precision** | x87 FPU REAL8 — 64-bit double precision |
| **Escape Radius** | \|z\|² > 4.0 |
| **Aspect Correction** | 2.2× vertical (compensates for tall console fonts) |
| **Color Mapping** | `(iterations_used % 15) + 1` → palette lookup |

---

##  Assembly Concepts Demonstrated

| Concept | Implementation |
|---------|----------------|
| **x87 FPU arithmetic** | `fld`, `fmul`, `fadd`, `fsub`, `fabs`, `fcomp`, `fnstsw`, `sahf` |
| **Loops & conditionals** | Nested row/column loops, iteration loop with escape check |
| **Procedures** | `RenderMandelbrot`, `DrawScreen`, `HandleInput` with `pushad`/`popad` |
| **Memory management** | 3,304-byte screen buffer, palette arrays, FPU working variables |
| **Win32 API** | `GetStdHandle`, `SetConsoleScreenBufferSize` |
| **I/O & strings** | Menu system, status bar, `Gotoxy`, `SetTextColor`, `WriteChar` |
| **Bitwise operations** | `xor curFractal, 1` for toggle |

---

##  Interesting Coordinates

| Location | X (×100) | Y (×100) | Zoom |
|----------|:--------:|:--------:|:----:|
| Full set | -50 | 0 | — |
| Seahorse valley | -75 | 10 | 200 |
| Spiral arm | -75 | 5 | 500 |
| Mini Mandelbrot | -177 | 0 | 400 |

> Use menu option **2** to enter these coordinates, then zoom deeper with `+` !

---

##  License

This project was developed as a course project for **CS 226L — Computer Organization and Assembly Language Lab**.
