;=====================================================================
;                    S N A K E   G A M E
;          COAL Project - EMU8086 Assembly Language
;---------------------------------------------------------------------
;  Group Members:
;      Atta ur Rehman     Reg No: 2512343
;      Ahmed Imran        Reg No: 2512106
;
;  Subject : Computer Organization and Assembly Language (COAL)
;  Tool    : EMU8086 (8086 Microprocessor Emulator)
;
;  HOW TO PLAY:
;      W = Move Up      S = Move Down
;      A = Move Left    D = Move Right
;      P = Pause        Q = Quit
;      Eat the food (*) to grow longer and score points.
;      Bonus food ($) is worth 50 points. Every 5 food items
;      you advance a stage: more obstacles (X) appear and the
;      snake gets faster. You have 3 lives.
;      Do not hit the walls, the obstacles or your own body!
;
;  COURSE TOPICS USED IN THIS PROJECT:
;      Week 9  : Stack, Pointer Registers (IP, SP, BP), Procedures
;                -> CALL/RET procedures, PUSH/POP, BP stack frame
;                   in printNumber (parameter passed on stack)
;      Week 10 : Logical Instructions NOT, AND, OR
;                -> AND converts key to uppercase, NOT toggles
;                   pause, OR forces random seed non-zero
;      Week 11 : XOR, CMP, TEST
;                -> XOR in random generator, CMP in all collision
;                   checks, TEST reads direction flag bits
;      Week 12 : Flow Control, JMP, Conditional/Unconditional Jumps
;                -> game loop, menu and collision decisions
;      Week 13 : Shift, Rotate, MUL, DIV, Decimal Input/Output
;                -> SHR/ROL in random generator, MUL for score,
;                   DIV in decimal output procedure, decimal
;                   input for difficulty selection
;      Week 14 : Arithmetic Expressions, MUL/IMUL/DIV/IDIV
;                -> delay = 19 - level*5, final score =
;                   food*10*level (IMUL), rating = score/100 (IDIV)
;      Week 15 : RET Instruction, Interrupts INT 10h and INT 21h
;                -> INT 10h video (mode, cursor, colored chars)
;                   INT 21h DOS (keyboard, printing, time, exit)
;=====================================================================

.model small
.stack 100h

.data
    ;---------------- Messages ( $-terminated for INT 21h AH=09h ) ----
    msgTitle     db 'S N A K E   G A M E$'
    msgSubTitle  db 'COAL Project - EMU8086 Assembly Language$'
    msgName1     db 'Atta ur Rehman      Reg No: 2512343$'
    msgName2     db 'M. Mustanser        Reg No: 2512298$'
    msgName3     db 'Ahmed Imran         Reg No: 2512106$'
    msgHow1      db 'Eat food (*) to grow. Bonus ($) = 50 points!$'
    msgHow4      db 'Avoid walls, obstacles (X) and yourself! 3 lives.$'
    msgHow2      db 'W = Up    S = Down    A = Left    D = Right$'
    msgHow3      db 'P = Pause             Q = Quit$'
    msgDiff      db 'Select difficulty (1=Easy  2=Medium  3=Hard): $'
    msgControls  db 'W/A/S/D - Move     P - Pause     Q - Quit$'
    msgScore     db 'SCORE: $'
    msgLength    db 'LENGTH: $'
    msgStage     db 'STAGE: $'
    msgLives     db 'LIVES: $'
    msgLevel     db 'LEVEL: $'
    msgHigh      db 'High Score: $'
    msgNewHigh   db '*** NEW HIGH SCORE! ***$'
    msgLifeLost  db 'LIFE LOST! Lives left: $'
    msgGameOver  db 'G A M E   O V E R !$'
    msgFinal     db 'Final Score (with level bonus): $'
    msgFood      db 'Food Eaten: $'
    msgRating    db 'Rating: $'
    msgStars     db ' star(s)$'
    msgAgain     db 'Play again? (Y/N): $'

    ;---------------- Game variables ----------------------------------
    snakeX    db 100 dup(0)   ; X coordinate of each segment
    snakeY    db 100 dup(0)   ; Y coordinate of each segment
    snakeLen  dw 3            ; current length of snake
    direction db 01h          ; direction flag bits:
                              ;   01h=Right 02h=Left 04h=Up 08h=Down
    foodX     db 0            ; food column
    foodY     db 0            ; food row
    foodCount dw 0            ; number of food items eaten
    level     db 1            ; difficulty level 1..3
    delayVal  dw 14           ; speed control (outer delay loop)
    randSeed  dw 1234h        ; seed for random number generator
    paused    db 0            ; 1 = game paused
    gameOver  db 0            ; 1 = game finished
    tailX     db 0            ; saved tail position (for erasing)
    tailY     db 0
    score     dw 0            ; accumulated score (+10 food, +50 bonus)
    stage     dw 1            ; stage increases every 5 food items
    lives     db 3            ; remaining lives
    highScore dw 0            ; best final score this session
    died      db 0            ; 1 = snake just crashed
    foodIsBonus db 0          ; 1 = current food is bonus ($)
    foodAttr  db 0Eh          ; food color (blinked with XOR)
    obsX      db 24 dup(0)    ; obstacle columns (max 24)
    obsY      db 24 dup(0)    ; obstacle rows
    obsCount  dw 0            ; current number of obstacles
    targetObs dw 0            ; obstacles required for this stage
    obsTmpX   db 0            ; temporary obstacle position
    obsTmpY   db 0

.code
;=====================================================================
; MAIN PROCEDURE
;=====================================================================
main proc
    mov ax, @data
    mov ds, ax

    call showWelcome          ; title screen + difficulty (decimal input)

restart_game:
    call initGame             ; reset snake, border, food, score

game_loop:
    call readInput            ; poll keyboard (INT 21h)
    cmp gameOver, 1           ; CMP instruction (Week 11)
    je game_over              ; conditional jump (Week 12)

    cmp paused, 1
    jne not_paused
    call delayProc            ; while paused, just wait
    jmp game_loop             ; unconditional jump (Week 12)

not_paused:
    call moveSnake            ; shift body, move head
    call updateGame           ; collisions, food, drawing
    cmp died, 1               ; did the snake crash?
    je handle_death
    call blinkFood            ; blink food color (XOR, Week 11)
    call delayProc            ; control game speed
    jmp game_loop

handle_death:
    dec lives                 ; one life lost
    cmp lives, 0
    je game_over              ; no lives left -> game over
    call lifeLost             ; show message
    call respawnSnake         ; reset snake, redraw field, countdown
    jmp game_loop

game_over:
    call gameOverScreen       ; returns AL = 'Y' or 'N'
    cmp al, 'Y'
    je restart_game

    mov ax, 0003h             ; restore video mode / cursor
    int 10h
    mov ah, 4Ch               ; DOS exit (INT 21h, Week 15)
    int 21h
main endp

;=====================================================================
; clearScreen - set 80x25 color text mode and hide cursor
; Uses INT 10h AH=00h (set mode) and AH=01h (cursor shape)
;=====================================================================
clearScreen proc
    push ax
    push bx
    push cx
    push dx
    mov ah, 00h
    mov al, 03h               ; 80x25 color text mode
    int 10h                   ; INT 10h (Week 15)
    mov ah, 01h               ; set cursor shape
    mov ch, 20h               ; CH bit 5 = 1 hides the cursor
    mov cl, 00h
    int 10h
    pop dx
    pop cx
    pop bx
    pop ax
    ret                       ; RET instruction (Week 15)
clearScreen endp

;=====================================================================
; printAt - print $-terminated string at row DH, column DL
; Input : DH = row, DL = column, SI = offset of string
; Uses INT 10h AH=02h (set cursor) and INT 21h AH=09h (print string)
;=====================================================================
printAt proc
    push ax
    push bx
    push dx
    mov ah, 02h               ; set cursor position
    mov bh, 0                 ; video page 0
    int 10h
    mov dx, si                ; DS:DX -> string
    mov ah, 09h               ; print string
    int 21h                   ; INT 21h (Week 15)
    pop dx
    pop bx
    pop ax
    ret
printAt endp

;=====================================================================
; drawChar - draw one colored character on screen
; Input : AL = character, BL = color attribute, DH = row, DL = col
; Uses INT 10h AH=02h (cursor) and AH=09h (write char + attribute)
;=====================================================================
drawChar proc
    push ax
    push bx
    push cx
    push dx
    push ax                   ; save character (stack, Week 9)
    mov ah, 02h               ; set cursor position
    mov bh, 0
    int 10h
    pop ax                    ; AL = character again
    mov ah, 09h               ; write character and attribute
    mov bh, 0
    mov cx, 1                 ; write it once
    int 10h
    pop dx
    pop cx
    pop bx
    pop ax
    ret
drawChar endp

;=====================================================================
; showWelcome - title screen, group names, instructions and
; difficulty selection (decimal input procedure, Week 13)
;=====================================================================
showWelcome proc
    push ax
    push bx
    push cx
    push dx
    push si

    call clearScreen

    mov dh, 4
    mov dl, 30
    lea si, msgTitle
    call printAt

    mov dh, 6
    mov dl, 19
    lea si, msgSubTitle
    call printAt

    mov dh, 8
    mov dl, 24
    lea si, msgName1
    call printAt

    mov dh, 9
    mov dl, 24
    lea si, msgName2
    call printAt

    mov dh, 10
    mov dl, 24
    lea si, msgName3
    call printAt

    mov dh, 12
    mov dl, 15
    lea si, msgHow1
    call printAt

    mov dh, 13
    mov dl, 24
    lea si, msgHow2
    call printAt

    mov dh, 14
    mov dl, 24
    lea si, msgHow3
    call printAt

    mov dh, 15
    mov dl, 15
    lea si, msgHow4
    call printAt

    mov dh, 17
    mov dl, 17
    lea si, msgDiff
    call printAt

    ;--- Decimal input: read one digit, convert ASCII to number ---
diff_loop:
    mov ah, 01h               ; read character with echo
    int 21h                   ; AL = typed character
    sub al, 30h               ; ASCII digit -> numeric value
    cmp al, 1                 ; CMP (Week 11)
    jb diff_loop              ; below 1 -> ask again (Week 12)
    cmp al, 3
    ja diff_loop              ; above 3 -> ask again
    mov level, al             ; save difficulty level

    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
showWelcome endp

;=====================================================================
; seedRandom - seed the random generator from the system time
; Uses INT 21h AH=2Ch (get time), ROL (Week 13), XOR (Week 11),
; OR (Week 10)
;=====================================================================
seedRandom proc
    push ax
    push bx
    push cx
    push dx
    mov ah, 2Ch
    int 21h                   ; CH=hour CL=min DH=sec DL=1/100 sec
    mov ax, dx                ; seconds + hundredths
    mov cl, 3
    rol ax, cl                ; rotate left (Week 13)
    xor ax, cx                ; mix in hour/minutes (Week 11 XOR)
    or ax, 0001h              ; seed must never be zero (Week 10 OR)
    mov randSeed, ax
    pop dx
    pop cx
    pop bx
    pop ax
    ret
seedRandom endp

;=====================================================================
; nextRand - Linear Feedback Shift Register (LFSR) random generator
; Uses SHR (Week 13) and XOR (Week 11). Returns random value in AX.
;=====================================================================
nextRand proc
    mov ax, randSeed
    shr ax, 1                 ; shift right, LSB goes to Carry Flag
    jnc nr_noxor              ; if carry = 0, skip feedback
    xor ax, 0B400h            ; XOR feedback taps (Week 11)
nr_noxor:
    mov randSeed, ax
    ret
nextRand endp

;=====================================================================
; genFood - place food at a random empty cell and draw it
; Uses DIV (Week 13) for range limiting:  value MOD range
;=====================================================================
genFood proc
    push ax
    push bx
    push cx
    push dx
    push si

    ;--- every 5th food is bonus: (foodCount+1) MOD 5 = 0 ---
    mov ax, foodCount
    inc ax
    xor dx, dx
    mov bx, 5
    div bx                    ; DX = (foodCount+1) MOD 5 (DIV)
    cmp dx, 0
    jne gf_normal
    mov foodIsBonus, 1
    jmp gf_position
gf_normal:
    mov foodIsBonus, 0
gf_position:

    mov cx, 50                ; maximum retries to find empty cell
gf_try:
    call nextRand             ; AX = random number
    xor dx, dx                ; clear DX for division (XOR, Week 11)
    mov bx, 74                ; interior width (columns 3..76)
    div bx                    ; DX = AX MOD 74 (DIV, Week 13)
    add dl, 3                 ; shift into interior
    mov foodX, dl

    call nextRand
    xor dx, dx
    mov bx, 19                ; interior height (rows 4..22)
    div bx                    ; DX = AX MOD 19
    add dl, 4
    mov foodY, dl

    ;--- make sure food is not on the snake body ---
    xor si, si
    push cx                   ; save retry counter (stack, Week 9)
    mov cx, snakeLen
gf_check:
    mov al, snakeX[si]
    cmp al, foodX
    jne gf_next
    mov al, snakeY[si]
    cmp al, foodY
    je gf_on_snake
gf_next:
    inc si
    loop gf_check
    pop cx

    ;--- make sure food is not on an obstacle ---
    cmp obsCount, 0
    je gf_draw
    xor si, si
    push cx
    mov cx, obsCount
gf_obs_check:
    mov al, obsX[si]
    cmp al, foodX
    jne gf_obs_next
    mov al, obsY[si]
    cmp al, foodY
    je gf_on_obs
gf_obs_next:
    inc si
    loop gf_obs_check
    pop cx
    jmp gf_draw               ; empty cell found
gf_on_obs:
    pop cx
    jmp gf_retry

gf_on_snake:
    pop cx
gf_retry:
    loop gf_try               ; try another random position

gf_draw:
    cmp foodIsBonus, 1
    je gf_bonus_attr
    mov foodAttr, 0Eh         ; normal food: bright yellow
    jmp gf_do_draw
gf_bonus_attr:
    mov foodAttr, 0Fh         ; bonus food: bright white
gf_do_draw:
    call drawFood

    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
genFood endp

;=====================================================================
; drawBorder - draw the playing field walls
; Field interior: columns 3..76, rows 4..22
;=====================================================================
drawBorder proc
    push ax
    push bx
    push cx
    push dx

    ;--- top and bottom walls (rows 3 and 23, columns 2..77) ---
    mov cx, 76
    mov dl, 2
border_tb:
    mov dh, 3
    mov al, '#'
    mov bl, 0Bh               ; bright cyan
    call drawChar
    mov dh, 23
    mov al, '#'
    mov bl, 0Bh
    call drawChar
    inc dl
    loop border_tb

    ;--- left and right walls (columns 2 and 77, rows 4..22) ---
    mov cx, 19
    mov dh, 4
border_side:
    mov dl, 2
    mov al, '#'
    mov bl, 0Bh
    call drawChar
    mov dl, 77
    mov al, '#'
    mov bl, 0Bh
    call drawChar
    inc dh
    loop border_side

    pop dx
    pop cx
    pop bx
    pop ax
    ret
drawBorder endp

;=====================================================================
; drawSnake - draw the whole snake (used at game start)
;=====================================================================
drawSnake proc
    push ax
    push bx
    push cx
    push dx
    push si

    xor si, si                ; SI = segment index (XOR clears)
    mov cx, snakeLen
ds_loop:
    mov dl, snakeX[si]
    mov dh, snakeY[si]
    cmp si, 0                 ; is this the head?
    jne ds_body
    mov al, 'O'
    mov bl, 0Ah               ; bright green head
    jmp ds_draw
ds_body:
    mov al, 'o'
    mov bl, 02h               ; green body
ds_draw:
    call drawChar
    inc si
    loop ds_loop

    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
drawSnake endp

;=====================================================================
; printNumber - decimal output procedure (Week 13)
; The value is passed ON THE STACK and read through BP,
; demonstrating stack frames (Week 9: SP, BP, procedures).
;   Usage:  push value
;           call printNumber
;           add sp, 2
; Digits are produced by repeated DIV by 10 and reversed
; using PUSH/POP on the stack.
;=====================================================================
printNumber proc
    push bp                   ; save old BP
    mov bp, sp                ; BP points to stack frame
    push ax
    push bx
    push cx
    push dx

    mov ax, [bp+4]            ; parameter: [BP]=old BP, [BP+2]=return
                              ; address (IP), [BP+4]=value
    cmp ax, 0
    jne pn_convert
    mov dl, '0'               ; special case: print single zero
    mov ah, 02h
    int 21h
    jmp pn_done

pn_convert:
    xor cx, cx                ; CX = digit counter
    mov bx, 10
pn_div_loop:
    xor dx, dx                ; clear DX before DIV
    div bx                    ; AX = quotient, DX = remainder
    push dx                   ; push digit on stack (Week 9)
    inc cx
    cmp ax, 0
    jne pn_div_loop

pn_print_loop:
    pop dx                    ; pop digits in reverse order
    add dl, 30h               ; numeric digit -> ASCII
    mov ah, 02h               ; print character
    int 21h
    loop pn_print_loop

pn_done:
    pop dx
    pop cx
    pop bx
    pop ax
    pop bp                    ; restore BP
    ret
printNumber endp

;=====================================================================
; printScoreLine - display SCORE, LENGTH, STAGE, LIVES, LEVEL
; on row 1, using the decimal output procedure (Week 13)
;=====================================================================
printScoreLine proc
    push ax
    push bx
    push cx
    push dx
    push si

    mov dh, 1
    mov dl, 2
    lea si, msgScore
    call printAt

    mov ax, score             ; accumulated score (+10 / +50 bonus)
    push ax                   ; pass value on stack
    call printNumber
    add sp, 2                 ; clean stack (SP adjustment, Week 9)

    lea si, msgLength
    mov dh, 1
    mov dl, 18
    call printAt
    mov ax, snakeLen
    push ax
    call printNumber
    add sp, 2

    lea si, msgStage
    mov dh, 1
    mov dl, 32
    call printAt
    mov ax, stage
    push ax
    call printNumber
    add sp, 2

    lea si, msgLives
    mov dh, 1
    mov dl, 44
    call printAt
    mov al, lives
    xor ah, ah                ; AX = lives
    push ax
    call printNumber
    add sp, 2

    lea si, msgLevel
    mov dh, 1
    mov dl, 56
    call printAt
    mov al, level
    xor ah, ah                ; AX = level
    push ax
    call printNumber
    add sp, 2

    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
printScoreLine endp

;=====================================================================
; initGame - reset all variables and draw the starting screen
; Delay is an arithmetic expression: delayVal = 19 - level * 5
; (Week 14)
;=====================================================================
initGame proc
    push ax
    push bx
    push cx
    push dx
    push si

    call clearScreen

    mov snakeLen, 3
    mov foodCount, 0
    mov score, 0
    mov stage, 1
    mov lives, 3
    mov obsCount, 0
    mov foodIsBonus, 0
    mov direction, 01h        ; start moving right
    mov paused, 0
    mov gameOver, 0
    mov died, 0

    ;--- delayVal = 19 - level * 5  (arithmetic expression) ---
    mov al, level
    mov bl, 5
    mul bl                    ; AX = level * 5 (MUL)
    mov bx, 19
    sub bx, ax                ; BX = 19 - level*5
    mov delayVal, bx

    ;--- snake starting position: head (20,12), body behind it ---
    mov snakeX, 20
    mov snakeY, 12
    mov si, 1
    mov al, 19
    mov snakeX[si], al
    mov al, 12
    mov snakeY[si], al
    mov si, 2
    mov al, 18
    mov snakeX[si], al
    mov al, 12
    mov snakeY[si], al

    call seedRandom

    ;--- title and controls lines ---
    mov dh, 0
    mov dl, 30
    lea si, msgTitle
    call printAt

    mov dh, 2
    mov dl, 20
    lea si, msgControls
    call printAt

    call drawBorder
    call printScoreLine
    call drawSnake
    call placeObstacles       ; stage 1 obstacles
    call genFood
    call countdown            ; 3-2-1 before the snake moves

    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
initGame endp

;=====================================================================
; readInput - poll keyboard without stopping the game
; INT 21h AH=0Bh checks if a key is ready, AH=08h reads it.
; AND converts the key to uppercase (Week 10).
; TEST + AND block 180-degree reversal (Week 10/11).
;=====================================================================
readInput proc
    push ax
    push bx

    mov ah, 0Bh               ; check keyboard status
    int 21h                   ; AL = FFh if key ready, else 00h
    cmp al, 0
    je ri_done                ; no key -> keep moving

    mov ah, 08h               ; read key without echo
    int 21h                   ; AL = key pressed
    and al, 0DFh              ; convert to uppercase (AND, Week 10)

    cmp al, 'Q'
    je ri_quit
    cmp al, 'P'
    je ri_pause
    cmp al, 'W'
    je ri_up
    cmp al, 'S'
    je ri_down
    cmp al, 'A'
    je ri_left
    cmp al, 'D'
    je ri_right
    jmp ri_done               ; ignore other keys

ri_quit:
    mov gameOver, 1
    jmp ri_done

ri_pause:
    not paused                ; toggle pause flag (NOT, Week 10)
    and paused, 01h           ; keep only bit 0 (AND, Week 10)
    jmp ri_done

ri_up:
    mov bl, 04h
    jmp ri_setdir
ri_down:
    mov bl, 08h
    jmp ri_setdir
ri_left:
    mov bl, 02h
    jmp ri_setdir
ri_right:
    mov bl, 01h

ri_setdir:
    ; Block changing direction along the same axis.
    ; This prevents the snake reversing into itself.
    mov al, direction
    and al, 03h               ; horizontal bits of current direction
    jz ri_check_vert          ; current direction is vertical
    test bl, 03h              ; TEST instruction (Week 11)
    jnz ri_done               ; new dir also horizontal -> ignore
    jmp ri_apply
ri_check_vert:
    test bl, 0Ch              ; vertical bits of new direction
    jnz ri_done               ; new dir also vertical -> ignore
ri_apply:
    mov direction, bl

ri_done:
    pop bx
    pop ax
    ret
readInput endp

;=====================================================================
; moveSnake - shift every body segment forward, then move the head
; TEST reads the direction flag bits (Week 11)
;=====================================================================
moveSnake proc
    push ax
    push bx
    push cx
    push si

    ;--- save tail position (needed to erase or to grow) ---
    mov si, snakeLen
    dec si                    ; SI = last segment index
    mov al, snakeX[si]
    mov tailX, al
    mov al, snakeY[si]
    mov tailY, al

    ;--- shift body: segment[i] = segment[i-1], from tail to neck ---
    mov si, snakeLen
    dec si                    ; destination index = len-1
    mov bx, si
    dec bx                    ; source index = len-2
    mov cx, snakeLen
    dec cx                    ; iterations = len-1
ms_shift:
    mov al, snakeX[bx]
    mov snakeX[si], al
    mov al, snakeY[bx]
    mov snakeY[si], al
    dec si
    dec bx
    loop ms_shift

    ;--- move head according to direction flag bits ---
    test direction, 01h       ; moving right? (TEST, Week 11)
    jz ms_not_right
    mov al, snakeX
    inc al
    mov snakeX, al
    jmp ms_done
ms_not_right:
    test direction, 02h       ; moving left?
    jz ms_not_left
    mov al, snakeX
    dec al
    mov snakeX, al
    jmp ms_done
ms_not_left:
    test direction, 04h       ; moving up?
    jz ms_down
    mov al, snakeY
    dec al
    mov snakeY, al
    jmp ms_done
ms_down:                      ; otherwise moving down
    mov al, snakeY
    inc al
    mov snakeY, al

ms_done:
    pop si
    pop cx
    pop bx
    pop ax
    ret
moveSnake endp

;=====================================================================
; beep - short sound when food is eaten (BEL character)
;=====================================================================
beep proc
    push ax
    push dx
    mov dl, 07h               ; BEL
    mov ah, 02h
    int 21h
    pop dx
    pop ax
    ret
beep endp

;=====================================================================
; updateGame - collision detection, food handling and drawing
; CMP + conditional jumps (Week 11/12), TEST for speed-up
;=====================================================================
updateGame proc
    push ax
    push bx
    push cx
    push dx
    push si

    ;--- wall collision: head must stay inside the border ---
    mov al, snakeX
    cmp al, 2                 ; left wall column
    jbe ug_dead
    cmp al, 77                ; right wall column
    jae ug_dead
    mov al, snakeY
    cmp al, 3                 ; top wall row
    jbe ug_dead
    cmp al, 23                ; bottom wall row
    jae ug_dead

    ;--- self collision: head against every body segment ---
    mov si, 1
    mov cx, snakeLen
    dec cx
ug_self:
    mov al, snakeX
    cmp al, snakeX[si]
    jne ug_self_next
    mov al, snakeY
    cmp al, snakeY[si]
    je ug_dead                ; head touched body -> game over
ug_self_next:
    inc si
    loop ug_self

    ;--- obstacle collision: head against every obstacle ---
    cmp obsCount, 0
    je ug_no_obs
    xor si, si
    mov cx, obsCount
ug_obs:
    mov al, snakeX
    cmp al, obsX[si]
    jne ug_obs_next
    mov al, snakeY
    cmp al, obsY[si]
    je ug_dead                ; head hit obstacle -> crash
ug_obs_next:
    inc si
    loop ug_obs
ug_no_obs:

    ;--- food collision ---
    mov al, snakeX
    cmp al, foodX
    jne ug_no_food
    mov al, snakeY
    cmp al, foodY
    jne ug_no_food

    ;--- food eaten: grow, score, new food, speed up ---
    inc foodCount
    cmp foodIsBonus, 1        ; bonus food worth 50, normal 10
    je ug_bonus_score
    add score, 10
    jmp ug_scored
ug_bonus_score:
    add score, 50
ug_scored:
    call beep
    cmp snakeLen, 100         ; maximum length reached?
    jae ug_food_nogrow
    inc snakeLen              ; grow by one segment
    mov si, snakeLen
    dec si                    ; new last segment = old tail cell
    mov al, tailX
    mov snakeX[si], al
    mov al, tailY
    mov snakeY[si], al
    jmp ug_food_done

ug_food_nogrow:
    mov dl, tailX             ; cannot grow: erase tail as normal
    mov dh, tailY
    mov al, ' '
    mov bl, 07h
    call drawChar

ug_food_done:
    call genFood              ; place next food
    call printScoreLine       ; refresh score display

    ; speed up every 2 food items (TEST low bit, Week 11)
    mov ax, foodCount
    test al, 01h
    jnz ug_draw               ; odd count -> keep speed
    cmp delayVal, 3           ; minimum delay floor
    jbe ug_stage_check
    dec delayVal              ; smaller delay = faster snake

ug_stage_check:
    ;--- stage up every 5 food: foodCount MOD 5 = 0 (DIV) ---
    mov ax, foodCount
    xor dx, dx
    mov bx, 5
    div bx                    ; DX = foodCount MOD 5
    cmp dx, 0
    jne ug_draw
    inc stage                 ; next stage: more obstacles
    call placeObstacles
    call printScoreLine       ; refresh stage display
    jmp ug_draw

ug_no_food:
    ;--- erase the old tail cell ---
    mov dl, tailX
    mov dh, tailY
    mov al, ' '
    mov bl, 07h
    call drawChar

ug_draw:
    ;--- redraw neck segment as body (it was the old head) ---
    mov si, 1
    mov dl, snakeX[si]
    mov dh, snakeY[si]
    mov al, 'o'
    mov bl, 02h
    call drawChar

    ;--- draw new head ---
    mov dl, snakeX
    mov dh, snakeY
    mov al, 'O'
    mov bl, 0Ah               ; bright green
    call drawChar
    jmp ug_done

ug_dead:
    ; mark the crash point with a red X
    mov dl, snakeX
    mov dh, snakeY
    mov al, 'X'
    mov bl, 0Ch               ; bright red
    call drawChar
    mov died, 1               ; main loop handles lives / game over

ug_done:
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
updateGame endp

;=====================================================================
; delayProc - software delay loop controlling game speed
; Smaller delayVal = faster snake. If the game feels too fast or
; too slow on your PC, adjust delayVal values or the EMU8086
; execution speed slider.
;=====================================================================
delayProc proc
    push bx
    push cx
    mov cx, delayVal          ; outer loop count
delay_outer:
    mov bx, 007Fh             ; inner loop count (very light, EMU8086-tuned)
delay_inner:
    dec bx
    jnz delay_inner
    loop delay_outer
    pop cx
    pop bx
    ret
delayProc endp

;=====================================================================
; gameOverScreen - final score with level bonus and star rating
; finalScore = score * level            (IMUL, Week 14)
; rating     = finalScore / 100         (IDIV, Week 14)
; High score is kept in memory across restarts (CMP, Week 11)
; Returns AL = 'Y' to play again, anything else to exit
;=====================================================================
gameOverScreen proc
    push bx
    push cx
    push dx
    push si

    call clearScreen

    mov dh, 7
    mov dl, 30
    lea si, msgGameOver
    call printAt

    ;--- final score = score * level ---
    mov ax, score
    mov bl, level
    xor bh, bh                ; BX = level
    imul bx                   ; DX:AX = score * level (IMUL, Week 14)
    push ax                   ; save final score for rating

    ;--- high score check (CMP, Week 11) ---
    cmp ax, highScore
    jbe go_no_new_high
    mov highScore, ax
    mov dh, 8
    mov dl, 28
    lea si, msgNewHigh
    call printAt
go_no_new_high:

    mov dh, 10
    mov dl, 22
    lea si, msgFinal
    call printAt
    mov ax, score
    mov bl, level
    xor bh, bh
    imul bx                   ; recompute final score for display
    push ax
    call printNumber
    add sp, 2

    mov dh, 11
    mov dl, 22
    lea si, msgFood
    call printAt
    mov ax, foodCount
    push ax
    call printNumber
    add sp, 2

    mov dh, 12
    mov dl, 22
    lea si, msgHigh
    call printAt
    mov ax, highScore
    push ax
    call printNumber
    add sp, 2

    ;--- rating = finalScore / 100, maximum 5 stars (IDIV) ---
    mov dh, 13
    mov dl, 22
    lea si, msgRating
    call printAt

    pop ax                    ; restore final score
    cwd                       ; sign-extend AX into DX:AX
    mov bx, 100
    idiv bx                   ; AX = finalScore / 100 (IDIV, Week 14)
    cmp ax, 5
    jbe rating_ok
    mov ax, 5                 ; cap rating at 5 stars
rating_ok:
    push ax
    call printNumber
    add sp, 2
    lea si, msgStars
    mov ah, 09h
    mov dx, si
    int 21h

    mov dh, 15
    mov dl, 30
    lea si, msgAgain
    call printAt

    mov ah, 01h               ; read answer with echo
    int 21h
    and al, 0DFh              ; uppercase (AND, Week 10)

    pop si
    pop dx
    pop cx
    pop bx
    ret
gameOverScreen endp

;=====================================================================
; drawFood - draw the food character with its current color
; Normal food '*' yellow, bonus food '$' white/magenta blink
;=====================================================================
drawFood proc
    push ax
    push bx
    push dx
    mov dl, foodX
    mov dh, foodY
    cmp foodIsBonus, 1
    je df_bonus
    mov al, '*'
    jmp df_draw
df_bonus:
    mov al, '$'
df_draw:
    mov bl, foodAttr
    call drawChar
    pop dx
    pop bx
    pop ax
    ret
drawFood endp

;=====================================================================
; blinkFood - toggle food color bits with XOR (Week 11)
;=====================================================================
blinkFood proc
    xor foodAttr, 0Ah         ; flip color bits (XOR)
    call drawFood
    ret
blinkFood endp

;=====================================================================
; placeObstacles - add obstacles until obsCount = stage * 3
; (maximum 24). Positions are random (LFSR + DIV modulus) and
; avoid the snake, the food, other obstacles and the start area.
; Uses MUL for the target count (Week 13).
;=====================================================================
placeObstacles proc
    push ax
    push bx
    push cx
    push dx
    push si

    mov ax, stage
    mov bx, 3
    mul bx                    ; AX = stage * 3 (MUL, Week 13)
    cmp ax, 24
    jbe po_target_ok
    mov ax, 24                ; cap at 24 obstacles
po_target_ok:
    mov targetObs, ax

po_loop:
    mov ax, obsCount
    cmp ax, targetObs
    jae po_done               ; enough obstacles for this stage

    mov cx, 50                ; maximum retries per obstacle
po_try:
    call nextRand
    xor dx, dx
    mov bx, 74
    div bx                    ; DX = random MOD 74 (DIV)
    add dl, 3
    mov obsTmpX, dl
    call nextRand
    xor dx, dx
    mov bx, 19
    div bx                    ; DX = random MOD 19
    add dl, 4
    mov obsTmpY, dl

    ;--- keep the snake start area clear (row 12, cols 15-26) ---
    cmp obsTmpY, 12
    jne po_check_snake
    cmp obsTmpX, 15
    jb po_check_snake
    cmp obsTmpX, 26
    ja po_check_snake
    jmp po_retry

po_check_snake:
    xor si, si
    push cx
    mov cx, snakeLen
po_snake_loop:
    mov al, snakeX[si]
    cmp al, obsTmpX
    jne po_snake_next
    mov al, snakeY[si]
    cmp al, obsTmpY
    je po_bad
po_snake_next:
    inc si
    loop po_snake_loop
    pop cx

    ;--- not on the food ---
    mov al, foodX
    cmp al, obsTmpX
    jne po_check_obs
    mov al, foodY
    cmp al, obsTmpY
    je po_retry

po_check_obs:
    cmp obsCount, 0
    je po_accept
    xor si, si
    push cx
    mov cx, obsCount
po_obs_loop:
    mov al, obsX[si]
    cmp al, obsTmpX
    jne po_obs_next
    mov al, obsY[si]
    cmp al, obsTmpY
    je po_bad
po_obs_next:
    inc si
    loop po_obs_loop
    pop cx
    jmp po_accept

po_bad:
    pop cx
po_retry:
    loop po_try
    jmp po_done               ; could not place more, continue game

po_accept:
    mov si, obsCount
    mov al, obsTmpX
    mov obsX[si], al
    mov al, obsTmpY
    mov obsY[si], al
    inc obsCount
    mov dl, obsTmpX
    mov dh, obsTmpY
    mov al, 'X'
    mov bl, 06h               ; brown/orange obstacle
    call drawChar
    jmp po_loop

po_done:
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
placeObstacles endp

;=====================================================================
; drawObstacles - redraw all obstacles (used after respawn)
;=====================================================================
drawObstacles proc
    push ax
    push bx
    push cx
    push dx
    push si
    cmp obsCount, 0
    je do_done
    xor si, si
    mov cx, obsCount
do_loop:
    mov dl, obsX[si]
    mov dh, obsY[si]
    mov al, 'X'
    mov bl, 06h
    call drawChar
    inc si
    loop do_loop
do_done:
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
drawObstacles endp

;=====================================================================
; countdown - show 3, 2, 1 in the center before play starts
; Decimal digit output with delay (Week 13)
;=====================================================================
countdown proc
    push ax
    push bx
    push cx
    push dx
    mov cx, 3
cd_loop:
    mov dl, 39
    mov dh, 12
    mov al, cl
    add al, 30h               ; number -> ASCII digit
    mov bl, 0Eh               ; bright yellow
    call drawChar
    push cx                   ; save counter (stack, Week 9)
    call delayProc
    pop cx
    loop cd_loop
    mov dl, 39                ; erase the last digit
    mov dh, 12
    mov al, ' '
    mov bl, 07h
    call drawChar
    pop dx
    pop cx
    pop bx
    pop ax
    ret
countdown endp

;=====================================================================
; lifeLost - message shown when the snake crashes but lives remain
;=====================================================================
lifeLost proc
    push ax
    push dx
    push si
    mov dh, 12
    mov dl, 28
    lea si, msgLifeLost
    call printAt
    mov al, lives
    xor ah, ah
    push ax
    call printNumber          ; decimal output (Week 13)
    add sp, 2
    call delayProc
    call delayProc
    call delayProc
    pop si
    pop dx
    pop ax
    ret
lifeLost endp

;=====================================================================
; respawnSnake - reset snake after losing a life and redraw field
; Score, stage, obstacles and food are kept; length resets to 3.
;=====================================================================
respawnSnake proc
    push ax
    push bx
    push cx
    push dx
    push si

    mov died, 0
    mov direction, 01h        ; moving right again
    mov snakeLen, 3
    mov snakeX, 20
    mov snakeY, 12
    mov si, 1
    mov al, 19
    mov snakeX[si], al
    mov al, 12
    mov snakeY[si], al
    mov si, 2
    mov al, 18
    mov snakeX[si], al
    mov al, 12
    mov snakeY[si], al

    call clearScreen
    mov dh, 0
    mov dl, 30
    lea si, msgTitle
    call printAt
    mov dh, 2
    mov dl, 20
    lea si, msgControls
    call printAt
    call drawBorder
    call printScoreLine
    call drawObstacles
    call drawSnake
    call drawFood
    call countdown

    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
respawnSnake endp

end main
