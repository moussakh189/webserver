.intel_syntax noprefix
.globl _start

.section .text
_start:
    mov rdi, 10
    mov rsi, 1
    mov rdx, 0
    mov rax, 41
    syscall  # create socket 

    mov r12 , rax

    mov rdi, r12
    mov rsi, 41           # IPv6 settings
    mov rdx, 26           # IPV6_V6ONLY
    lea r10, [rip+off]    # where the value is
    mov r8, 4             # its size
    mov rax, 54
    syscall

    mov rdi, r12
    lea rsi, [rip+addr]
    mov rdx, 28
    mov rax,49
    syscall # bind

    mov rdi, r12
    mov rsi, 0
    mov rax, 50
    syscall  # listen

    mov rdi,r12
    mov rsi,0
    mov rdx,0
    mov rax, 43
    syscall   # accepts
 

    mov rdi, 0      # exit code
    mov rax, 60      # syscall: exit
    syscall
.section .data 
addr:
    .word 10              # IPv6
    .word 0x5000          # port 80
    .long 0               # flow info
    .zero 16              # address ::
    .long 0               # scope id
off:
    .long 0               # 0 = off
