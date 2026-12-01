# Implementing Bootloader from scratch for intel 80386 processor

## Requirements
- nasm
 ```
 sudo apt install nasm
 ```
- qemu
 ```
 sudo apt install qemu-system
 ```

## How to compile and run it

```
nasm my_bootloader.asm -f bin -o my_bootloader.bin

qemu-system-i386 my_bootloader.bin
```
## Things that I implemented till now
- A multi-stage bootloader
-  Giving a choice to user to jump in 32-bit protected mode or stay in 16-bit real mode and play a game
- Building Global Descriptor Table(GDT), loading it and then switching to 32-bit protected mode using far jump
- Build a snake game in 16-bit real mode

## References
```
Writing a simple Operating System from Scratch by Nick Blundell
```
### Note
- I build the game completely on my own so it will not be present in the Nick Blundell book and there are also
some other things where my implementation is different from the implementation given in book like in book
bootloader is single stage but I implemented multi-stage bootloader
