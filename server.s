.intel_syntax noprefix
.globl _start

.section .text
_start:
    mov rdi, 10
    mov rsi, 1
    mov rdx, 0
    mov rax, 41
    syscall  # create socket 

    mov r12 , rax  # r12 = listening socket

    mov rdi, r12
    mov rsi, 41           # IPv6 settings
    mov rdx, 26           # IPV6_V6ONLY
    lea r10, [rip+off]    # where the value is
    mov r8, 4             # its size
    mov rax, 54
    syscall

    # bind(r12, addr, 28)
    mov rdi, r12
    lea rsi, [rip+addr]
    mov rdx, 28
    mov rax,49
    syscall # bind


    # listen(r12, 0)
    mov rdi, r12
    mov rsi, 0
    mov rax, 50
    syscall  # listen
  accept_loop:
    mov rdi,r12
    mov rsi,0
    mov rdx,0
    mov rax, 43
    syscall   # accepts

    mov r13, rax 

    # fork()

    mov rax, 57 
    syscall 
    cmp rax, 0 
    je child


    mov rdi, r13              # parent doesn't need this visitor
    mov rax, 3
    syscall
    jmp accept_loop

  child: 
     mov rdi, r12 
     mov rax, 3 

     syscall

    sub rsp, 2048 
    mov rdi, r13
    mov rsi, rsp
    mov rdx, 1024
    mov rax, 0 
    syscall


    lea rbx, [rsp+4]
    mov rcx, rbx


    find_space:
    cmp byte ptr [rcx], 32   
    je found_space
    inc rcx
    jmp find_space
    found_space:
    mov byte ptr [rcx], 0 



    mov rdi, rbx
    mov rsi, 0
    mov rdx, 0
    mov rax, 2
    syscall
    mov r15, rax 


    mov rdi, r15
    lea rsi, [rsp+1024]
    mov rdx, 1024
    mov rax, 0
    syscall
    mov r14, rax  


    mov rdi, r15
    mov rax, 3
    syscall


    mov rdi, r13
    lea rsi, [rip+response]
    mov rdx, 19
    mov rax, 1
    syscall



     mov rdi, r13
    lea rsi, [rsp+1024]
    mov rdx, r14
    mov rax, 1
    syscall


    mov rdi, r13
    mov rax, 3
    syscall

    mov rdi, 0      # exit code for the child while the parrent keeps looping 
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
response:
    .ascii "HTTP/1.0 200 OK\r\n\r\n"
