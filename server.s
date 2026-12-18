.intel_syntax noprefix
.globl _start
.equ USE_DOCROOT, 1

.section .text
_start:
    mov rdi, 10
    mov rsi, 1
    mov rdx, 0
    mov rax, 41
    syscall 

    test rax, rax        
    js fatal

    mov r12 , rax  # r12 = listening socket

    mov rdi, r12
    mov rsi, 41           # IPv6 settings
    mov rdx, 26           # IPV6_V6ONLY
    lea r10, [rip+off]    # where the value is
    mov r8, 4             # its size
    mov rax, 54
    syscall

    test rax, rax            # NEW
    js fatal


    mov rdi, r12
    mov rsi, 1         # SOL_SOCKET
    mov rdx, 2         # SO_REUSEADDR
    lea r10, [rip+one] # value = 1 (on)
    mov r8, 4
    mov rax, 54
    syscall


    # bind(r12, addr, 28)
    mov rdi, r12
    lea rsi, [rip+addr]
    mov rdx, 28
    mov rax,49
    syscall # bind
    test rax, rax
    js fatal


    # listen(r12, 128)
    mov rdi, r12
    mov rsi, 128
    mov rax, 50
    syscall  # listen
  accept_loop:
    mov rdi,r12
    mov rsi,0
    mov rdx,0
    mov rax, 43
    syscall   # accepts

    test rax, rax
    js accept_loop  

    mov r13, rax 

    # fork()

    mov rax, 57 
    syscall 
    test rax, rax
    jz child


    mov rdi, r13              # parent doesn't need this visitor or fork failed 
    mov rax, 3
    syscall
    jmp accept_loop

  child: 
     mov rdi, r12 
     mov rax, 3 

     syscall

    sub rsp, 4096 
    mov rdi, r13
    mov rsi, rsp
    mov rdx, 1023
    mov rax, 0 
    syscall
        
    test rax, rax
    jle close_and_exit

     mov r14, rax       # r14 = request length
    mov byte ptr [rsp+r14], 0


    cmp r14, 5
    jb send_400

    cmp dword ptr [rsp], 0x20544547     # "GET " little-endian
    jne send_400

    lea rbx, [rsp+4]         # rbx = start of path
    cmp byte ptr [rbx], 47  # path must start with '/'
    jne send_400

    mov rcx, rbx
    lea rdx, [rsp+r14]


  find_space:
     cmp rcx, rdx           
    jae send_400
    cmp byte ptr [rcx], 32   
    je found_space
    inc rcx
    jmp find_space
  found_space:
    mov byte ptr [rcx], 0 

    mov rax, rcx            
    sub rax, rbx            # FIX: rax = path LENGTH, not a stack address
    cmp rax, 200
    ja send_400


# path traversal check, reject any ".." anywhere in the path
  mov rsi, rbx
check_dots:
    mov al, byte ptr [rsi]
    test al, al
    jz path_ok
    cmp al, 46               # '.'
    jne next_char
    cmp byte ptr [rsi+1], 46 # '.' again?
    je send_403
next_char:
    inc rsi
    jmp check_dots
path_ok:

.if USE_DOCROOT
    # NEW: build "www" + path in [rsp+1024]
    lea rdi, [rsp+1024]
    lea rsi, [rip+docroot]
    mov rcx, 3               # strlen("www")
    rep movsb
    mov rsi, rbx
copy_path:
    lodsb
    stosb
    test al, al
    jnz copy_path
    lea rdi, [rsp+1024]      # rdi = path to open
.else
    mov rdi, rbx
.endif

    mov rsi, 0               # O_RDONLY
    mov rdx, 0
    mov rax, 2
    syscall   
    test rax, rax            # NEW: file missing / no permission
    js send_404
    mov r15, rax
               


 
    mov rdi, r15
    lea rsi, [rsp+2048]
    mov rdx, 2048
    mov rax, 0
    syscall
    mov r14, rax  


    mov rdi, r15
    mov rax, 3
    syscall

    test r14, r14            # read failed (e.g. path was a directory)
    js send_404


    mov rdi, r13
    lea rsi, [rip+response]
    mov rdx, 19
    mov rax, 1
    syscall



    mov rdi, r13
    lea rsi, [rsp+2048]
    mov rdx, r14
    mov rax, 1
    syscall
    jmp close_and_exit



send_400:
    lea rsi, [rip+resp_400]
    mov rdx, OFFSET resp_400_len
    jmp send_error
send_403:
    lea rsi, [rip+resp_403]
    mov rdx, OFFSET resp_403_len
    jmp send_error
send_404:
    lea rsi, [rip+resp_404]
    mov rdx, OFFSET resp_404_len
send_error:
    mov rdi, r13
    mov rax, 1
    syscall

close_and_exit:
    mov rdi, r13
    mov rax, 3
    syscall
    mov rdi, 0
    mov rax, 60
    syscall

fatal:                       
    mov rdi, 1
    mov rax, 60
    syscall
.section .data 
addr:
    .word 10              # IPv6
    .word 0x5000          # port 80
    .long 0               # flow info
    .zero 16              # address ::
    .long 0               # scope id
off:
    .long 0
one:
    .long 1
docroot:
    .ascii "www"
response:
    .ascii "HTTP/1.0 200 OK\r\n\r\n"
resp_400:
    .ascii "HTTP/1.0 400 Bad Request\r\n\r\n"
.equ resp_400_len, . - resp_400
resp_403:
    .ascii "HTTP/1.0 403 Forbidden\r\n\r\n"
.equ resp_403_len, . - resp_403
resp_404:
    .ascii "HTTP/1.0 404 Not Found\r\n\r\n"
.equ resp_404_len, . - resp_404