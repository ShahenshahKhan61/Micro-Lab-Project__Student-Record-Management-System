org 100h

main_menu:
    ; Print the main dashboard interface
    call display_menu
   
    ; Get user choice selection
    mov ah, 01h
    int 21h
    sub al, '0'          ; Convert ASCII character to raw integer number
   
    ; Route selection to the corresponding modules
    cmp al, 1
    je option_input
   
    cmp al, 2
    je option_display
   
    cmp al, 3
    je option_topper
   
    cmp al, 4
    je option_search
   
    cmp al, 5
    je option_exit
   
    ; If invalid option is chosen, loop back safely
    jmp main_menu

; ---- Menu Option Routers ----
option_input:
    call input_records
    jmp main_menu

option_display:
    call display_table
    jmp main_menu

option_topper:
    call find_topper
    jmp main_menu

option_search:
    call search_student
    jmp main_menu

option_exit:
    mov ah, 4ch        ; Graceful DOS execution exit
    int 21h

; ---------------------------------------------------------
; PROCEDURE: display_menu
; ---------------------------------------------------------
display_menu proc
    mov ah, 09h
    lea dx, menu_title
    int 21h
    ret
display_menu endp

; ---------------------------------------------------------
; PROCEDURE: input_records
; ---------------------------------------------------------
input_records proc
    mov ah, 09h
    lea dx, msg_stu
    int 21h

    mov ah, 01h
    int 21h
    sub al, 48
    cmp al, 5
    jge save_stu
    mov al, 5           ; Enforce minimum 5 students
save_stu:
    mov stu_count, al

    mov ah, 09h
    lea dx, msg_sub
    int 21h

    mov ah, 01h
    int 21h
    sub al, 48
    cmp al, 3
    jge save_sub
    mov al, 3           ; Enforce minimum 3 subjects
save_sub:
    mov sub_count, al

    mov al, stu_count
    mov ah, 0
    mov cx, ax          ; Outer Student Loop counter

    mov si, 0           ; Offset tracking for NAMES array (Steps by 20 bytes)
    mov di, 0           ; Index tracking for TOTALS/MARKS elements (Steps by 1 byte)

student_loop:
    push cx            

    mov ah, 09h
    lea dx, msg_name
    int 21h

    lea dx, buffer
    mov ah, 0Ah
    int 21h

    ; Pre-initialize target string buffer block entirely with spaces
    mov bx, 0
clear_name_space:
    mov names[si+bx], ' '
    inc bx
    cmp bx, 20
    jne clear_name_space

    ; Copy raw contents of buffered input safely
    mov bx, 0
copy_name:
    mov al, buffer[bx+2]
    cmp al, 13          ; Break immediately if we hit Enter
    je name_done
    cmp al, '$'        
    je name_done
   
    mov names[si+bx], al
    inc bx
    cmp bx, 20
    jne copy_name
name_done:

    ; Marks gathering
    mov total[di], 0    
    mov cl, sub_count
    mov ch, 0
    mov bp, cx          ; BP tracks remaining subjects inside loop

mark_loop:
    mov ah, 09h
    lea dx, msg_mark
    int 21h

    lea dx, markbuf
    mov ah, 0Ah
    int 21h

    lea bx, markbuf
    add bx, 2           ; Offset beyond header components
    mov ax, 0           ; Clear accumulator for score

convert:
    mov cl, [bx]
    cmp cl, 13          
    je store

    sub cl, 48          
   
    mov dh, 10
    mul dh              ; AL = AL * 10
   
    mov ch, 0          
    add ax, cx          ; Add the new single digit
    inc bx
    jmp convert

store:
    cmp ax, 100
    jg mark_loop        ; Out-of-bounds safety check validation

    add total[di], al   ; Append validated score data safely to total array
    dec bp
    jnz mark_loop

    add si, 20          ; Step to next 20-byte string name chunk
    inc di              ; Step to next evaluation byte array offset

    pop cx              
    loop student_loop

    call process_records
    ret
input_records endp

; ---------------------------------------------------------
; PROCEDURE: process_records
; ---------------------------------------------------------
process_records proc
    mov si, 0          

process_loop:
    mov al, total[si]
    mov ah, 0          

    mov bl, sub_count
    cmp bl, 0
    je skip_div        

    div bl              
    mov average[si], al
    jmp grade_part

skip_div:
    mov average[si], 0

grade_part:
    mov al, average[si]

    cmp al, 90
    jge assign_A
    cmp al, 80
    jge assign_B
    cmp al, 70
    jge assign_C
    cmp al, 60
    jge assign_D

    mov grade[si], 'F'
    jmp next_proc

assign_A:
    mov grade[si], 'A'
    jmp next_proc
assign_B:
    mov grade[si], 'B'
    jmp next_proc
assign_C:
    mov grade[si], 'C'
    jmp next_proc
assign_D:
    mov grade[si], 'D'

next_proc:
    inc si
    mov al, stu_count
    mov ah, 0
    cmp si, ax          
    jne process_loop
    ret
process_records endp

; ---------------------------------------------------------
; PROCEDURE: display_table
; ---------------------------------------------------------
display_table proc
    mov ah, 09h
    lea dx, msg_tbl_hdr
    int 21h

    mov al, stu_count
    mov ah, 0
    mov cx, ax
   
    mov si, 0          
    mov di, 0          

print_row_loop:
    push cx

    mov bx, 0
print_name_char:
    mov dl, names[di+bx]
    mov ah, 02h
    int 21h
    inc bx
    cmp bx, 20
    jne print_name_char

    mov ah, 09h
    lea dx, msg_spacer
    int 21h

    mov al, total[si]
    mov ah, 0
    call print_numeric

    lea dx, msg_spacer
    mov ah, 09h
    int 21h

    mov al, average[si]
    mov ah, 0
    call print_numeric

    lea dx, msg_spacer
    mov ah, 09h
    int 21h

    mov dl, grade[si]
    mov ah, 02h
    int 21h

    mov ah, 09h
    lea dx, newline
    int 21h

    inc si
    add di, 20
    pop cx
    loop print_row_loop
    ret
display_table endp

; ---------------------------------------------------------
; PROCEDURE: find_topper
; ---------------------------------------------------------
find_topper proc
    mov al, stu_count
    mov ah, 0
    mov cx, ax
   
    mov si, 0
    mov bl, 0          
    mov di, 0          

find_loop:
    mov al, average[si]
    cmp al, bl
    jle not_higher
    mov bl, al          
    mov di, si          
not_higher:
    inc si
    loop find_loop

    mov ah, 09h
    lea dx, msg_top_banner
    int 21h

    mov ax, di
    mov dl, 20
    mul dl
    mov bx, ax          

    mov cx, 0
print_top_name:
    mov dl, names[bx]
    mov ah, 02h
    int 21h
    inc bx
    inc cx
    cmp cx, 20
    jne print_top_name

    mov ah, 09h
    lea dx, msg_top_score
    int 21h
   
    mov al, bl
    mov ah, 0
    call print_numeric
   
    mov ah, 09h
    lea dx, newline
    int 21h
    ret
find_topper endp

; ---------------------------------------------------------
; PROCEDURE: search_student
; ---------------------------------------------------------
search_student proc
    mov ah, 09h
    lea dx, msg_srch_prompt
    int 21h

    lea dx, buffer
    mov ah, 0Ah
    int 21h

    mov bx, 0
pad_search_key:
    mov al, buffer[bx+2]
    cmp al, 13
    je fill_search_spaces
    mov markbuf[bx], al  
    inc bx
    cmp bx, 20
    jne pad_search_key
fill_search_spaces:
    cmp bx, 20
    jge init_search
    mov markbuf[bx], ' '
    inc bx
    jmp fill_search_spaces

init_search:
    mov al, stu_count
    mov ah, 0
    mov cx, ax
    mov si, 0          
    mov di, 0          

search_outer:
    push cx
    mov bx, 0          

compare_loop:
    mov al, names[di+bx]
    cmp al, markbuf[bx]
    jne search_failed_mismatch
    inc bx
    cmp bx, 20
    jne compare_loop

    pop cx
    mov ah, 09h
    lea dx, msg_match_found
    int 21h
   
    mov bx, 0
print_matched_name:
    mov dl, names[di+bx]
    mov ah, 02h
    int 21h
    inc bx
    cmp bx, 20
    jne print_matched_name
   
    mov ah, 09h
    lea dx, msg_spacer
    int 21h
   
    mov al, average[si]
    mov ah, 0
    call print_numeric
   
    mov dl, 32
    mov ah, 02h
    int 21h
    mov dl, grade[si]
    int 21h
   
    mov ah, 09h
    lea dx, newline
    int 21h
    ret

search_failed_mismatch:
    inc si
    add di, 20          
    pop cx
    loop search_outer

    mov ah, 09h
    lea dx, msg_not_found
    int 21h
    ret
search_student endp

; ---------------------------------------------------------
; UTILITY: print_numeric
; ---------------------------------------------------------
print_numeric proc
    push bx
    push cx
    push dx
    mov bx, 10
    mov cx, 0
convert_digits:
    mov dx, 0
    div bx
    push dx
    inc cx
    cmp ax, 0
    jne convert_digits
show_digits:
    pop dx
    add dl, '0'
    mov ah, 02h
    int 21h
    loop show_digits
    pop dx
    pop cx
    pop bx
    ret
print_numeric endp

; Variable and text allocations remain placed strictly
; under the execution loops to protect program entry.
newline          db 13, 10, '$'
msg_spacer       db '    $',

menu_title       db 13, 10, '========================================='
                 db 13, 10, '    STUDENT RECORD MANAGEMENT SYSTEM     '
                 db 13, 10, '========================================='
                 db 13, 10, ' 1. Enter Academic Records'
                 db 13, 10, ' 2. View Score Summary Report Table'
                 db 13, 10, ' 3. View Top Class Performer'
                 db 13, 10, ' 4. Search Student Record by Name'
                 db 13, 10, ' 5. Exit Application Execution'
                 db 13, 10, '========================================='
                 db 13, 10, 'Select option: $'

msg_stu          db 13, 10, 'Enter students count (min 5): $'
msg_sub          db 13, 10, 'Enter subjects count (min 3): $'
msg_name         db 13, 10, 'Enter Student Name (max 20): $'
msg_mark         db 13, 10, 'Enter Subject Score (0-100): $'

msg_tbl_hdr      db 13, 10, 'NAME                    TOTAL   AVERAGE  GRADE'
                 db 13, 10, '----------------------------------------------$', 13, 10
msg_top_banner   db 13, 10, '>>> TOP CLASS PERFORMER HIGHLIGHT <<<', 13, 10, 'Student Name: $'
msg_top_score    db ' | Highest Average Score attained: $'

msg_srch_prompt  db 13, 10, 'Enter Target Student Search Name: $'
msg_match_found  db 13, 10, 'Match Found Profile: ', 13, 10, '$'
msg_not_found    db 13, 10, 'Error: Student Target Record details not found!$', 13, 10

stu_count        db 5
sub_count        db 3

buffer           db 22, 0, 22 dup('$')  
markbuf          db 22, 0, 22 dup('$')  

names            db 100 dup(' ')        
total            db 5 dup(0)            
average          db 5 dup(0)            
grade            db 5 dup('$')