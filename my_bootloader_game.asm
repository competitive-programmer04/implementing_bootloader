; 16-bit real mode game

[bits 16]

my_game:
  call reset_game_variables
  jmp my_game_start

  ; CONSTANTS
  VIDEOGRAMEM equ 0xA000
  BGCOLOR equ 0x01
  APPLECOLOR equ 0x04
  SNAKECOLOR equ 0x02
  MAX_SNAKE_LEN equ 50
  ; 1 body part of snake is a 4x4 grid block
  ; number of columns = 320/4 = 80
  ; number of rows = 200/4 = 50
  MAX_WIDTH equ 80
  MAX_HEIGHT equ 50

 ; DATA ARRAYS & VARIABLES
  SNAKE_XPOS_ARR:
    times MAX_SNAKE_LEN db 0x00
  SNAKE_YPOS_ARR:
    times MAX_SNAKE_LEN db 0x00
  INI_SNAKE_XPOS:
    db 78
  INI_SNAKE_YPOS:
    db 25
  APPLE_XPOS:
    db 39
  APPLE_YPOS:
    db 25
  CURR_SNAKE_LEN:
    dw 0x0001
  DIR_X:
    db 0x00
  DIR_Y:
    db 0x00
  PREV_X_TAIL:
    db 0x00
  PREV_Y_TAIL:
    db 0x00
  ret

reset_game_variables:
  mov byte [INI_SNAKE_XPOS], 78
  mov byte [INI_SNAKE_YPOS], 25
  mov byte [APPLE_XPOS], 39
  mov byte [APPLE_YPOS], 25
  mov word [CURR_SNAKE_LEN], 0x0001
  mov byte [DIR_X], 0x00
  mov byte [DIR_Y], 0x00
  mov byte [PREV_X_TAIL], 0x00
  mov byte [PREV_Y_TAIL], 0x00
  ret
  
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
  ;listening for user input
  call listen_user_inp

  ;updating the snake position
  call update_snake_position

  ;checking whether snake eat the apple or not
  call check_snake_eat_apple_or_not

  ;clear the screen
  call clear_game_screen

  ;drwing the snake
  call draw_snake

  ;drawing the apple
  call draw_apple

  ; pausing the cpu for some time
  mov cx, 0x0002
  mov dx, 0x0000
  mov ah, 0x86
  int 0x15  ; it will pause the cpu for cx:dx time in microseconds

  ; repeat the whole process until you wins or loose
  jmp my_game_loop

listen_user_inp:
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
  jmp done_user_inp

ARROW_DOWN:
  mov byte [DIR_X], 0
  mov byte [DIR_Y], 1
  jmp done_user_inp

ARROW_RIGHT:
  mov byte [DIR_X], 1
  mov byte [DIR_Y], 0
  jmp done_user_inp

ARROW_LEFT:
  mov byte [DIR_X], -1
  mov byte [DIR_Y], 0
  jmp done_user_inp

done_user_inp:
  ret

update_snake_position:
  ; storing the tail's previous position
  mov bx, [CURR_SNAKE_LEN]
  sub bx, 0x0001
  mov al, [SNAKE_XPOS_ARR + bx]
  mov [PREV_X_TAIL], al
  mov al, [SNAKE_YPOS_ARR + bx]
  mov [PREV_Y_TAIL], al
  ; moving the snake by shifting it's body parts
  mov bx, [CURR_SNAKE_LEN]
  sub bx, 0x0001
  my_update_snake_position_loop:
    cmp bx, 0x0000
    jle update_head
    mov al, [SNAKE_XPOS_ARR + bx - 1]
    mov [SNAKE_XPOS_ARR + bx], al
    mov al, [SNAKE_YPOS_ARR + bx - 1]
    mov [SNAKE_YPOS_ARR + bx], al
    sub bx, 0x0001
    jmp my_update_snake_position_loop

  update_head:
    mov al, [DIR_X]
    add [SNAKE_XPOS_ARR], al
    mov al, [DIR_Y]
    add [SNAKE_YPOS_ARR], al

  jmp check_collision

check_snake_eat_apple_or_not:
  mov al, [SNAKE_XPOS_ARR]
  mov ah, [SNAKE_YPOS_ARR]
  cmp al, [APPLE_XPOS]
  jne done_check_snake_eat_apple_or_not
  cmp ah, [APPLE_YPOS]
  je .snake_eat_apple
  jmp done_check_snake_eat_apple_or_not

.snake_eat_apple:
  call get_apple_at_random_pos
  mov bx, [CURR_SNAKE_LEN]
  mov al, [PREV_X_TAIL]
  mov [SNAKE_XPOS_ARR + bx], al
  mov al, [PREV_Y_TAIL]
  mov [SNAKE_YPOS_ARR + bx], al
  add bx, 0x0001
  mov [CURR_SNAKE_LEN], bx
  call check_win_condition
  jmp done_check_snake_eat_apple_or_not

done_check_snake_eat_apple_or_not:
  ret

clear_game_screen:
  mov ax, 0xA000
  mov es, ax
  xor di, di
  mov dx, 0x0064
  mov ax, 0x0140
  mul dx
  mov cx, ax
  mov al, BGCOLOR
  mov ah, BGCOLOR
  cld
  rep stosw
  ret

draw_snake:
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

check_collision:
  ;checking the collision of head with the walls
  mov al, [SNAKE_XPOS_ARR]
  mov ah, [SNAKE_YPOS_ARR]
  cmp al, MAX_WIDTH
  je end_game
  cmp ah, MAX_HEIGHT
  je end_game
  cmp al, 0x00
  je end_game
  cmp ah, 0x00
  je end_game
  ;checking the collision of tail with the walls
  mov bx, [CURR_SNAKE_LEN]
  sub bx, 0x0001
  mov al, [SNAKE_XPOS_ARR + bx]
  mov ah, [SNAKE_YPOS_ARR + bx]
  cmp al, MAX_WIDTH
  je end_game
  cmp ah, MAX_HEIGHT
  je end_game
  cmp al, 0x00
  je end_game
  cmp ah, 0x00
  je end_game
  ; checking the collison of head with other body parts
  mov al, [SNAKE_XPOS_ARR]
  mov ah, [SNAKE_YPOS_ARR]
  mov bx, [CURR_SNAKE_LEN]
  sub bx, 0x0001
  CHECK_HEAD_COLLISION:
    cmp bx, 0x0000
    jle done_check_collision
    cmp al, [SNAKE_XPOS_ARR + bx]
    jne next_iteration
    cmp ah, [SNAKE_YPOS_ARR + bx]
    je end_game
    next_iteration:
      sub bx, 0x0001
      jmp CHECK_HEAD_COLLISION

done_check_collision:
  ret

check_win_condition:
  mov bx, [CURR_SNAKE_LEN]
  cmp bx, MAX_SNAKE_LEN
  je end_game
  jmp done_check_win_condition

done_check_win_condition:
  ret

end_game:
  mov bx, [CURR_SNAKE_LEN]
  sub bx, 0x0001
  mov [MY_GAME_SCORE], bl
  mov ax, 0x0003 ; jumping back to 80x25 vga text mode
  int 0x10
  jmp END_MY_GAME
