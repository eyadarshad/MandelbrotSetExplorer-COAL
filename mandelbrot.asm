INCLUDE Irvine32.inc

; --- Safe High-Resolution Constants ---
SCR_W = 118       ; Safe width to prevent line-wrapping
SCR_H = 28        ; Safe height
BASE_ITER = 150   ; Slightly lowered to keep rendering fast

SMALL_RECT STRUCT
    Left    WORD ?
    Top     WORD ?
    Right   WORD ?
    Bottom  WORD ?
SMALL_RECT ENDS

COORD STRUCT
    X       WORD ?
    Y       WORD ?
COORD ENDS

.data
menuTitle   BYTE 13,10
            BYTE "  ===========================",13,10
            BYTE "    MANDELBROT SET EXPLORER     ",13,10
            BYTE "  ===========================",13,10
            BYTE "    1. Start Explorer (default view)",13,10
            BYTE "    2. Enter Coordinates (integer x100)",13,10
            BYTE "    3. Help / Controls",13,10
            BYTE "    4. Exit",13,10
            BYTE "  =============================================",13,10
            BYTE "    Select (1-4): ",0

helpText    BYTE 13,10
            BYTE "  ============= CONTROLS =============",13,10
            BYTE "    Arrow Keys : Pan view",13,10
            BYTE "    +  /  -    : Zoom in / out",13,10
            BYTE "    1 - 4      : Color palette",13,10
            BYTE "    I / O      : More / Less detail",13,10
            BYTE "    F          : Toggle fractal type",13,10
            BYTE "    R          : Reset to default view",13,10
            BYTE "    ESC        : Back to menu",13,10
            BYTE "  =====================================",13,10
            BYTE "  Interesting places to explore:",13,10
            BYTE "    Seahorse: X=-75, Y=10, Zoom=200",13,10
            BYTE "    Spiral:   X=-75, Y=5,  Zoom=500",13,10
            BYTE "    Mini:     X=-177,Y=0,  Zoom=400",13,10
            BYTE "  =====================================",13,10
            BYTE "    Press any key...",0

promptCX    BYTE 13,10,"    Enter Center X * 100 (e.g. -75 for -0.75): ",0
promptCY    BYTE "    Enter Center Y * 100 (e.g. 10 for 0.10): ",0
promptZoom  BYTE "    Enter Zoom level (e.g. 50): ",0
msgCoordOk  BYTE 13,10,"    Set! Press any key to render...",0

statusBar   BYTE " ESC:Menu Arrows:Pan +/-:Zoom 1-4:Color I/O:Detail F:Fractal R:Reset",0
msgRender   BYTE "  Rendering...",0

; --- Math and Aspect Ratio Constants ---
centerX     REAL8 -0.5
centerY     REAL8 0.0
pixelSize   REAL8 0.025      ; Base pixel size
aspectY     REAL8 2.2        ; Fixes vertical stretching from tall console fonts!
halfW       REAL8 59.0       ; 118 / 2
halfH       REAL8 14.0       ; 28 / 2
defCX       REAL8 -0.5
defCY       REAL8 0.0
defPS       REAL8 0.025
panStep     REAL8 3.0
zoomFIn     REAL8 0.7
zoomFOut    REAL8 1.428571
fFour       REAL8 4.0
fOne        REAL8 1.0
fHundred    REAL8 100.0

cx_val      REAL8 ?
cy_val      REAL8 ?
zr_val      REAL8 ?
zi_val      REAL8 ?
zr2_val     REAL8 ?
zi2_val     REAL8 ?
rowTemp     DWORD 0
colTemp     DWORD 0
maxIter     DWORD BASE_ITER
curPalette  DWORD 0
curFractal  DWORD 0
inputTemp   DWORD 0

hStdOut     DWORD ?
winRect     SMALL_RECT <>
bufSize     COORD <>

palette0    BYTE 0,1,9,3,11,2,10,6,14,4,12,5,13,7,15,8
palette1    BYTE 0,4,12,14,6,2,10,11,3,9,1,5,13,15,7,8
palette2    BYTE 0,1,9,11,3,10,2,6,14,12,4,5,13,7,15,8
palette3    BYTE 0,9,1,11,3,2,10,14,6,4,12,13,5,15,7,8

screenBuf   BYTE SCR_W * SCR_H DUP(0)

.code

main PROC
    INVOKE GetStdHandle, STD_OUTPUT_HANDLE
    mov hStdOut, eax

    ; Make buffer slightly wider to prevent exact-edge wrap glitches
    mov ax, SCR_W
    add ax, 2
    mov bufSize.X, ax
    mov ax, SCR_H
    add ax, 2 
    mov bufSize.Y, ax
    INVOKE SetConsoleScreenBufferSize, hStdOut, [bufSize]

menuLoop:
    mov eax, lightGreen + (black * 16)
    call SetTextColor
    call Clrscr
    mov edx, OFFSET menuTitle
    call WriteString
    call ReadInt
    cmp eax, 1
    je startDefault
    cmp eax, 2
    je enterCoords
    cmp eax, 3
    je showHelp
    cmp eax, 4
    je exitProg
    jmp menuLoop

showHelp:
    call Clrscr
    mov edx, OFFSET helpText
    call WriteString
    call ReadChar
    jmp menuLoop

startDefault:
    fld defCX
    fstp centerX
    fld defCY
    fstp centerY
    fld defPS
    fstp pixelSize
    mov curPalette, 0
    mov eax, BASE_ITER
    mov maxIter, eax
    jmp renderLoop

enterCoords:
    call Clrscr
    mov eax, lightCyan + (black * 16)
    call SetTextColor

    mov edx, OFFSET promptCX
    call WriteString
    call ReadInt
    mov inputTemp, eax
    finit
    fild inputTemp
    fdiv fHundred
    fstp centerX

    mov edx, OFFSET promptCY
    call WriteString
    call ReadInt
    mov inputTemp, eax
    finit
    fild inputTemp
    fdiv fHundred
    fstp centerY

    mov edx, OFFSET promptZoom
    call WriteString
    call ReadInt
    cmp eax, 1
    jl useDefZ
    mov inputTemp, eax
    finit
    fld fOne
    fild inputTemp
    fdivp ST(1), ST(0)
    fstp pixelSize
    jmp coordsDone
useDefZ:
    fld defPS
    fstp pixelSize
coordsDone:
    mov curPalette, 0
    mov eax, BASE_ITER
    mov maxIter, eax
    mov edx, OFFSET msgCoordOk
    call WriteString
    call ReadChar

renderLoop:
    call RenderMandelbrot
    call DrawScreen
    call HandleInput
    cmp eax, 0
    je menuLoop
    jmp renderLoop

exitProg:
    exit
main ENDP


RenderMandelbrot PROC
    pushad
    mov eax, white + (black * 16)
    call SetTextColor
    mov dl, 0
    mov dh, 0
    call Gotoxy
    mov edx, OFFSET msgRender
    call WriteString

    xor edi, edi
    mov rowTemp, 0

rowLoop:
    cmp rowTemp, SCR_H
    jge renderDone
    mov colTemp, 0

    ; --- Y Coordinate (once per row - only depends on rowTemp) ---
    finit
    fild rowTemp
    fsub halfH
    fmul pixelSize
    fmul aspectY
    fadd centerY
    fstp cy_val

colLoop:
    cmp colTemp, SCR_W
    jge nextRow

    ; --- X Coordinate (changes per column) ---
    finit
    fild colTemp
    fsub halfW
    fmul pixelSize
    fadd centerX
    fstp cx_val

    fldz
    fstp zr_val
    fldz
    fstp zi_val

    mov ecx, maxIter

iterLoop:
    ; Burning Ship: take |zr| and |zi| before squaring
    cmp curFractal, 1
    jne skipAbs
    fld zr_val
    fabs
    fstp zr_val
    fld zi_val
    fabs
    fstp zi_val
skipAbs:

    fld zr_val
    fmul zr_val
    fstp zr2_val

    fld zi_val
    fmul zi_val
    fstp zi2_val

    fld zr2_val
    fadd zi2_val
    fcomp fFour
    fnstsw ax
    sahf
    ja escaped

    fld zr2_val
    fsub zi2_val
    fadd cx_val

    fld zr_val
    fmul zi_val
    fadd ST(0), ST(0)
    fadd cy_val

    fstp zi_val
    fstp zr_val

    dec ecx
    jnz iterLoop

    mov BYTE PTR screenBuf[edi], 0
    jmp nextPixel

escaped:
    mov eax, maxIter
    sub eax, ecx
    xor edx, edx
    push ebx
    mov ebx, 15
    div ebx
    pop ebx
    inc edx
    mov BYTE PTR screenBuf[edi], dl

nextPixel:
    inc edi
    inc colTemp
    jmp colLoop

nextRow:
    inc rowTemp
    jmp rowLoop

renderDone:
    finit
    popad
    ret
RenderMandelbrot ENDP


DrawScreen PROC
    pushad
    call Clrscr
    xor edi, edi
    xor ebx, ebx

drawRow:
    cmp ebx, SCR_H
    jge drawStatus
    mov dh, bl
    mov dl, 0
    call Gotoxy
    xor esi, esi

drawCol:
    cmp esi, SCR_W
    jge drawNextRow

    movzx eax, BYTE PTR screenBuf[edi]
    push edi
    push esi
    push ebx

    mov edi, OFFSET palette0
    cmp curPalette, 1
    jne @F
    mov edi, OFFSET palette1
@@:
    cmp curPalette, 2
    jne @F
    mov edi, OFFSET palette2
@@:
    cmp curPalette, 3
    jne @F
    mov edi, OFFSET palette3
@@:
    movzx eax, BYTE PTR [edi + eax]
    call SetTextColor
    mov al, 219 ; ASCII solid block character
    call WriteChar

    pop ebx
    pop esi
    pop edi
    inc edi
    inc esi
    jmp drawCol

drawNextRow:
    inc ebx
    jmp drawRow

drawStatus:
    mov dh, SCR_H
    mov dl, 0
    call Gotoxy
    mov eax, white + (black * 16)
    call SetTextColor
    mov edx, OFFSET statusBar
    call WriteString

    popad
    ret
DrawScreen ENDP


HandleInput PROC
    call ReadChar
    mov ebx, 1

    cmp al, 1Bh
    je goMenu
    cmp al, '+'
    je doZoomIn
    cmp al, '='
    je doZoomIn
    cmp al, '-'
    je doZoomOut
    cmp al, '1'
    je doPal0
    cmp al, '2'
    je doPal1
    cmp al, '3'
    je doPal2
    cmp al, '4'
    je doPal3
    cmp al, 'f'
    je doToggleFractal
    cmp al, 'F'
    je doToggleFractal
    cmp al, 'r'
    je doReset
    cmp al, 'R'
    je doReset
    cmp al, 'i'
    je doIterUp
    cmp al, 'I'
    je doIterUp
    cmp al, 'o'
    je doIterDn
    cmp al, 'O'
    je doIterDn
    cmp ah, 48h
    je doUp
    cmp ah, 50h
    je doDown
    cmp ah, 4Bh
    je doLeft
    cmp ah, 4Dh
    je doRight
    mov eax, ebx
    ret

goMenu:
    xor eax, eax
    ret

doZoomIn:
    fld pixelSize
    fmul zoomFIn
    fstp pixelSize
    add maxIter, 25
    mov eax, ebx
    ret

doZoomOut:
    fld pixelSize
    fmul zoomFOut
    fstp pixelSize
    cmp maxIter, 100
    jle skipDec
    sub maxIter, 25
skipDec:
    mov eax, ebx
    ret

doUp:
    fld centerY
    fld pixelSize
    fmul panStep
    fsubp ST(1), ST(0)
    fstp centerY
    mov eax, ebx
    ret

doDown:
    fld centerY
    fld pixelSize
    fmul panStep
    faddp ST(1), ST(0)
    fstp centerY
    mov eax, ebx
    ret

doLeft:
    fld centerX
    fld pixelSize
    fmul panStep
    fsubp ST(1), ST(0)
    fstp centerX
    mov eax, ebx
    ret

doRight:
    fld centerX
    fld pixelSize
    fmul panStep
    faddp ST(1), ST(0)
    fstp centerX
    mov eax, ebx
    ret

doIterUp:
    add maxIter, 100
    mov eax, ebx
    ret

doIterDn:
    cmp maxIter, 100
    jle noDecI
    sub maxIter, 100
noDecI:
    mov eax, ebx
    ret

doPal0:
    mov curPalette, 0
    mov eax, ebx
    ret
doPal1:
    mov curPalette, 1
    mov eax, ebx
    ret
doPal2:
    mov curPalette, 2
    mov eax, ebx
    ret
doPal3:
    mov curPalette, 3
    mov eax, ebx
    ret

doToggleFractal:
    xor curFractal, 1
    mov eax, ebx
    ret

doReset:
    fld defCX
    fstp centerX
    fld defCY
    fstp centerY
    fld defPS
    fstp pixelSize
    mov curPalette, 0
    mov curFractal, 0
    mov eax, BASE_ITER
    mov maxIter, eax
    mov eax, ebx
    ret
HandleInput ENDP

END main