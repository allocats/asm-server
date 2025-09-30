global _start

%include "src/server/cached_files.asm"
%include "src/server/file_lookup.asm"

; Notes:

; r15 = file lookup table
; r14 = server socket fd
; r13 = epoll server fd 
; r12 = client fd

section .text
_start:
    lea r15, file_lookup_table

    mov rax, 1
    mov rdi, 1
    lea rsi, [server_start_msg]
    mov rdx, server_start_msg_len
    syscall

    mov rax, 41
    mov rdi, 2
    mov rsi, 1
    mov rdx, 0
    syscall

    test rax, rax
    js server_error
    mov r14, rax ; Store sock fd

    sub rsp, 16

    mov word [rsp], 2 
    mov word [rsp + 2], 0x391b
    mov dword [rsp + 4], 0
    mov qword [rsp + 8], 0

    mov rax, 49
    mov rdi, r14
    mov rsi, rsp
    mov rdx, 16
    syscall

    add rsp, 16
    test rax, rax
    js server_error

    mov rax, 50
    mov rdi, r14
    mov rsi, 1024
    syscall

    test rax, rax
    js server_error

    mov rax, 291
    xor rdi, rdi 
    syscall

    test rax, rax 
    js server_error

    mov r13, rax
    sub rsp, 12

    mov dword [rsp], 0x80000000 ; epollet sys/epoll.h (1u << 31)
    mov qword [rsp + 4], r14    ; socket fd

    mov rax, 233 
    mov rdi, r13 
    mov rsi, 1
    mov rdx, r14 
    mov r10, rsp
    syscall

    add rsp, 12

    test rax, rax 
    js server_error

    xor rbx, rbx

fork_loop:
    cmp rbx, 12 
    je parent_wait

    mov rax, 57
    syscall

    test rax, rax 
    jz epoll_wait_loop 

    js server_error

    inc rbx
    jmp fork_loop 

parent_wait:
    mov rax, 61
    xor rdi, rdi 
    xor rsi, rsi 
    xor rdx, rdx 
    xor r10, r10
    syscall

    test rax, rax 
    js server_error

    mov rax, 57
    syscall

    test rax, rax
    js server_error

    jmp parent_wait

epoll_wait_loop:

accept_loop:
    mov rax, 43
    mov rdi, r14
    xor rsi, rsi 
    xor rdx, rdx
    syscall

    test rax, rax
    js check_errno

    mov r12, rax ; store client fd

    sub rsp, 4096

    mov rax, 0 
    mov rdi, r12
    mov rsi, rsp 
    mov rdx, 4096 
    syscall 

    cmp rax, 0 
    jle client_disconnect

    mov rax, 1 
    mov rdi, r12
    mov rsi, [r15 + 4]
    mov rdx, [r15 + 12] 
    syscall

client_disconnect:
    add rsp, 4096
    mov rax, 3 
    mov rdi, r12
    syscall

    jmp accept_loop

check_errno:
    cmp rax, -11 
    je accept_loop

    cmp rax, -4
    je accept_loop

server_error:
    mov rax, 1 
    mov rdi, 1 
    lea rsi, [server_error_msg]
    mov rdx, server_error_msg_len
    syscall

    mov rdi, 1

server_exit:
    mov rax, 60
    syscall

section .data
server_start_msg: db "Server is starting now", 0x0a, 0
server_start_msg_len equ $ - server_start_msg

server_error_msg: db "Error! Server shutting down", 0x0a, 0
server_error_msg_len equ $ - server_error_msg

