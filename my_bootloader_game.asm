; 16-bit real mode game

[bits 16]

my_game:
  jmp my_game_start

  ; CONSTANTS
  VIDEOGRAMEM equ 0xA000
  BGCOLOR equ 0x0001
  APPLECOLOR equ 0x0004
  SNAKECOLOR equ 0x0002
  MAX_SNAKE_LEN equ 100
  ; 1 body part of snake is a 4x4 grid block
  ; number of columns = 320/4 = 80
  ; number of rows = 200/4 = 50
  MAX_WIDTH equ 0x50
  MAX_HEIGHT equ 0x32

  ; DATA ARRAYS & VARIABLES
  SNAKE_XPOS_ARR:
    times MAX_SNAKE_LEN db 0x00
  SNAKE_YPOS_ARR:
    times MAX_SNAKE_LEN db 0x00
  INI_SNAKE_XPOS:
    db 0x4D
  INI_SNAKE_YPOS:
    db 0x19
  APPLE_XPOS:
    db 0x27
  APPLE_YPOS:
    db 0x19
  CURR_SNAKE_LEN:
    dw 0x01
  DIR_X:
    db 0x00
  DIR_Y:
    db 0x00

my_game_start:
  ; switching to mode 0x13 => 320x200 vga graphics mode
  mov ax, 0x0013 ; ah = 0x00(video mode), al = 0x13(320x200 vga graphics mode)
  int 0x10

  ; storing the initial position of the snake in both arrays
  mov al, [INI_SNAKE_XPOS]
  mov ah, [INI_SNAKE_YPOS]
  mov [SNAKE_XPOS_ARR], al
  mov [SNAKE_YPOS_ARR], ah
  jmp my_game_loop

my_game_loop:
  ;clear the game screen
  call clear_game_screen

  ;draw the snake
  call draw_snake

  ; check for snake eat apple or not
  call check_snake_eat_apple_or_not

  ; drawing the apple on screen
  call draw_apple

  ; listening for user input
  call listen_user_inp

  ; pausing the cpu for some time
  mov cx, 0x0002
  mov dx, 0x0000
  mov ah, 0x86
  int 0x15  ; it will pause the cpu for cx:dx time in microseconds

  ; repeat the whole process until you wins or loose
  jmp my_game_loop

clear_game_screen:
  ; do something
  mov ax, 0xA000
  mov es, ax
  xor di, di
  mov dx, 0x0064
  mov ax, 0x0140
  mul dx
  mov cx, ax
  mov ax, 0x0001
  cld
  rep stosw
  ret

draw_apple:
  mov ax, 0xA000
  mov es, ax
  xor di, di
  movzx cx, byte [APPLE_XPOS]
  shl cx, 2
  movzx ax, byte [APPLE_YPOS]
  shl ax, 2
  imul ax, 0x0140
  add ax, cx
  mov di, ax
  mov al, APPLECOLOR
  mov ah, APPLECOLOR
  mov cx, 0x0004
  draw_my_apple:
    mov [es:di], ax
    mov [es:di+2], ax
    add di, 0x0140
    sub cx, 0x0001
    cmp cx, 0x0000
    jg draw_my_apple
  ret

draw_snake:
  ; do something
  mov ax, 0xA000
  mov es, ax
  xor di, di
  xor bx, bx
  my_snake_loop:
    cmp bx, [CURR_SNAKE_LEN]
    jge my_snake_loop_done
    movzx cx, byte [SNAKE_XPOS_ARR + bx]
    shl cx, 2
    movzx ax, byte [SNAKE_YPOS_ARR + bx]
    shl ax, 2
    imul ax, 0x0140
    add ax, cx
    mov di, ax
    mov al, SNAKECOLOR
    mov ah, SNAKECOLOR
    mov cx, 0x0004
    draw_row:
      mov [es:di], ax
      mov [es: di+2], ax
      add di, 0x0140
      sub cx, 0x0001
      cmp cx, 0x0000
      jg draw_row
   add bx, 0x0001
   jmp my_snake_loop

my_snake_loop_done:
  ret

listen_user_inp:
  ; do something
  ; Performing Non-Blocking I/O
  mov ah, 0x01
  int 0x16
  jz done_user_inp ; if zero flag = 1 user does not press a key 
                   ; else if zero flag = 0 user press a key
  ; Reading the key
  mov ah, 0x00
  int 0x16
  ; ARROW Keys does not have any ascii value
  cmp ah, 0x48 ; ARROW UP
  je ARROW_UP
  cmp ah, 0x50 ; ARROW DOWN
  je ARROW_DOWN
  cmp ah, 0x4D ; ARROW RIGHT
  je ARROW_RIGHT
  cmp ah, 0x4B ; ARROW LEFT
  je ARROW_LEFT
  jmp done_user_inp

ARROW_UP:
  mov byte [DIR_X], 0
  mov byte [DIR_Y], -1
  call update_snake_position
  jmp done_user_inp

ARROW_DOWN:
  mov byte [DIR_X], 0
  mov byte [DIR_Y], 1
  call update_snake_position
  jmp done_user_inp

ARROW_RIGHT:
  mov byte [DIR_X], 1
  mov byte [DIR_Y], 0
  call update_snake_position
  jmp done_user_inp

ARROW_LEFT:
  mov byte [DIR_X], -1
  mov byte [DIR_Y], 0
  call update_snake_position
  jmp done_user_inp

done_user_inp:
  ret

check_snake_eat_apple_or_not:
  mov al, [SNAKE_XPOS_ARR]
  mov ah, [SNAKE_YPOS_ARR]
  cmp al, [APPLE_XPOS]
  jne .snake_not_eat_apple
  cmp ah, [APPLE_YPOS]
  je .snake_eat_apple
  jmp .snake_not_eat_apple

.snake_not_eat_apple:
  ; do something
  ret

.snake_eat_apple:
  ; do something
  call get_apple_at_random_pos
  ;add [CURR_SNAKE_LEN], 0x0001
  ret

get_apple_at_random_pos:
  mov ax, 0x0040
  mov es, ax
  mov ax, word [es:0x006C]
  ; generating the random position in x
  xor dx, dx
  mov bx, 0x004D ; bx = 78
  div bx ; it will divide dx:ax with bx
         ; Quotient will be stored in ax
         ; remainder will be stored in dx
  add dx, 0x0001
  mov [APPLE_XPOS], dl
  ; generating random position in y
  mov ax, word [es:0x006C]
  ror ax, 5 ; rotating the leat significant 5 bits of ax to scramble it
  xor dx,dx
  mov bx, 0x0030 ; bx = 48
  div bx
  add dx, 0x0001
  mov [APPLE_YPOS], dl
  ret

update_snake_position:
  mov al, [DIR_X]
  add [SNAKE_XPOS_ARR], al
  mov al, [DIR_Y]
  add [SNAKE_YPOS_ARR], al
  ret

end_game:
  mov ax, 0x0003 ; jumping back to 80x25 vga text mode
  int 0x10
  ret
