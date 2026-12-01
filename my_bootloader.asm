;
; A simple multistage bootloader that will read 5 sectors from disk
;

[org 0x7C00]
[bits 16]

SECTION .text

stage1_start:
  ; 1st stage of bootlaoder

  xor ax, ax
  mov es, ax
  mov ds, ax
  mov ss, ax

  mov [BOOT_DRIVE], dl

  mov bp, 0x7C00 ; stack will start at memory address 0x7C00
                 ; and will grow downwards so it will always 
                 ; be below stage 1 bootloader
  mov sp, bp
  mov dl, [BOOT_DRIVE]
  mov ah, 0x02
  mov al, stage2_sectors
  mov ch, 0x00
  mov dh, 0x00
  mov cl, 0x02 ; we will read from 2nd sector
               ; because first is boot sector

  mov bx, 0x7E00 ; data of 2nd stage bootloader will be loaded
                 ; at memory address 0x0000:0x7E00 exactly where
                 ; the stage 1 bootloader is finished
                 ; [es:bx]
  
  int 0x13 ; for disk i/o
  jc disk_err

  ; jump to stage 2
  jmp stage2_start

disk_err:
  jmp $ ; halt

BOOT_DRIVE:
  db 0x00

times 510-($-stage1_start) db 0
dw 0xaa55

stage2_start:
  ; 2nd stage of bootloader
  mov dx, 0x0000 ; clearing dx to store new value
  mov dh, 0x05 ; we have to read 5 sectors
  mov dl, [BOOT_DRIVE] 
  mov cx, 0x0000
  add cl, 0x01
  add cl, stage2_sectors
  add cl, 0x01 ; so cl will point to the next sector that I want to read
  mov bx, stage2_end
  call disk_read

  mov dx, [stage2_end]
  call print_hex

  mov dx, [stage2_end + 512]
  call print_hex

  mov bx, NEWLINE_MSG
  call print_string

  mov bx, ASK_USER
  call print_string

  mov ah, 0x00 ; waiting for the user to press key
  int 0x16

  cmp al, 0x70 ; p
  je MY_PROT_MODE

  cmp al, 0x67 ; g
  je MY_GAME_MODE

  jmp $

%include "disk_reader.asm"
%include "print_hex.asm"
%include "print_string.asm"

ASK_USER:
  db "Type p for protected mode and g for game mode", 0
   
MY_PROT_MODE:
   mov bx, NEWLINE_MSG
   call print_string

   mov bx, MY_MSG
   call print_string

   call switch_to_pm

%include "gdt.asm"
%include "print_string_pm.asm"
%include "switch_to_pm.asm"

MY_MSG:
  db "Jumping from real mode to protected mode", 0

[bits 16]

MY_GAME_MODE:
  call my_game
  jmp END_MY_GAME

END_MY_GAME:
  mov ax, 0xB800 ; 80x25 vga text array starts at 0xB800:0x0000 = 0xB8000
  mov es, ax
  xor di, di ; first cell
  mov ax, 0x0720 ; ah = 0x07(grey-on-black), al = 0x20(space character)
  mov cx, 0x07D0 ; 80 x 25 vga text mode = 2000 cells
  cld ; used to unset DF(direction Flag)
  rep stosw ; reads the value of ax and write at [es:di] 
            ; if DF is 0 -> di += 2 else if DF = 1 -> di -= 2
            ; it decrements cx after each iteration and loop
            ; will from cx = something -> 0
  xor di, di
  mov ah, 0x0F
  jmp printing_game_score_msg 

  printing_game_score_msg:
    mov bx, GAME_SCORE_MSG
    print_my_game_score_msg:
      mov al, [bx]
      cmp al, 0x00
      je print_game_score
      mov [es:di], ax
      add di, 0x0002
      add bx, 0x0001
      jmp print_my_game_score_msg
    print_game_score:
      mov al, [MY_GAME_SCORE]
      add al, 48
      mov [es:di], ax
      xor di, di
      add di, 80 ; moving to the next line
      imul di, 2
      jmp print_normal_msg

  print_normal_msg:
    mov bx, END_GAME_MSG
    print_my_string:
      mov al, [bx]
      cmp al, 0x00
      je graphics_text_loop
      mov [es:di], ax
      add di, 0x0002
      add bx, 0x0001
      jmp print_my_string

  graphics_text_loop:
    mov ax, 0x0000 
    int 0x16
    cmp al, 0x79 ; y
    je MY_GAME_MODE
    cmp al, 0x59 ; Y
    je MY_GAME_MODE
    cmp al, 0x6E ; n
    je hang
    cmp al, 0x4E ; N
    je hang
    jmp graphics_text_loop

hang:
  jmp $

END_GAME_MSG:
  db "Game Over Want to play again [y/n]: ", 0

GAME_SCORE_MSG:
  db "Your Game Score is: ", 0

MY_GAME_SCORE:
  db 0x00
  
%include "my_bootloader_game.asm"

NEWLINE_MSG:
    db 0x0D, 0x0A, 0

stage2_end:

stage2_bytes equ (stage2_end - stage2_start)
stage2_sectors equ (stage2_bytes + 511)/512

; we will fill our extra space with some data
times (stage2_sectors * 512)- stage2_bytes db 0

; we will write the other 5 sectors with some data
times 256 dw 0xabab
times 256 dw 0xcdcd
times 256 dw 0xefef
times 256 dw 0xface
times 256 dw 0xabce
