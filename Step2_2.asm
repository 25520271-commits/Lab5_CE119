# Buoc 2.2: thu rieng bo phan tich voi gen_* gia
# m = 3 -> OP(m) = '<'
# Muc dich: kiem tra bo phan tich doc dung thu tu tinh truoc khi ghep voi
#   bo sinh ma. gen_* o day la ban GIA: chi in ra hau to, khong sinh ma may.
#
#   expr   -> sum { '<' sum }
#   sum    -> factor { '+' factor | '-' factor }
#   factor -> number | var | '(' expr ')'
#
# Ket qua mong doi:
#   9 - 4 - 2       ->  9 4 - 2 -      
#   9 - (4 - 2)     ->  9 4 2 - -       
#   a + (b - 3)     ->  a b 3 - +
#   a + b < d - 70  ->  a b + d 70 - <  
#
# Ma loi: E1 = sai cu phap, E2 = so > 32767, E3 = can qua 8 thanh ghi tam
# Thanh ghi danh rieng: $s0 = vi tri doc, $s1 = vi tri ghi (chua dung),
#   $s2 = d (so thanh ghi tam dang chua gia tri)


        .data
t1:     .asciiz "9 - 4 - 2"
t2:     .asciiz "9 - (4 - 2)"
t3:     .asciiz "a + (b - 3)"
t4:     .asciiz "a + b < d - 70"
tests:  .word t1, t2, t3, t4
src:    .word 0
arrow:  .asciiz "   ->  "
msg_e:  .asciiz "Loi E"
msg_c:  .asciiz " tai cot "
nl:     .asciiz "\n"

        .text
        .globl main
main:
        la    $s3, tests        # s3 = con tro bang test
        li    $s4, 4            # s4 = so test con lai
m_loop:
        beq   $s4, $zero, m_exit
        lw    $a0, 0($s3)
        li    $v0, 4            # in bieu thuc
        syscall
        la    $a0, arrow
        syscall
        lw    $s0, 0($s3)       # vi tri doc = dau chuoi
        sw    $s0, src
        li    $s2, 0            # d = 0
        jal   expr              # phan tich; gen_* gia in thu tu hau to
        li    $v0, 4
        la    $a0, nl
        syscall
        addi  $s3, $s3, 4
        addi  $s4, $s4, -1
        j     m_loop
m_exit:
        li    $v0, 10
        syscall

# compile_error: in loi roi dung chuong trinh
# Vao: $a0 = ma loi, $a1 = dia chi ky tu loi
compile_error:
        move  $t0, $a0
        move  $t1, $a1
        li    $v0, 4
        la    $a0, msg_e
        syscall
        move  $a0, $t0
        li    $v0, 1
        syscall
        li    $v0, 4
        la    $a0, msg_c
        syscall
        lw    $t2, src
        sub   $a0, $t1, $t2
        addi  $a0, $a0, 1
        li    $v0, 1
        syscall
        li    $v0, 10
        syscall

# peek: bo qua dau cach, tra ve ky tu hien tai 
# Tham so : khong co (dung $s0)
# Tra ve  : $v0 = ky tu; $s0 tro vao ky tu do
# Thanh ghi: $v0, $t0, $s0 (thu tuc la)
peek:
        lb    $v0, 0($s0)
        li    $t0, ' '
        bne   $v0, $t0, pk_done
        addi  $s0, $s0, 1       # bo qua dau cach
        j     peek
pk_done:
        jr    $ra

# expr: expr -> sum { OP sum }, OP(m) = '<'
# Tra ve  : ma cua expr da sinh; gia tri nam o TR(d-1)
expr:
        addi  $sp, $sp, -4
        sw    $ra, 0($sp)
        jal   sum
e_loop:
        jal   peek
        li    $t0, '<'          # OP(m)
        bne   $v0, $t0, e_done
        addi  $s0, $s0, 1       # doc qua OP
        jal   sum
        li    $a0, '<'          # OP(m)
        jal   gen_op
        j     e_loop
e_done:
        lw    $ra, 0($sp)
        addi  $sp, $sp, 4
        jr    $ra

# sum: sum -> factor
# Tra ve  : ma cua sum da sinh; gia tri nam o TR(d-1)
# Thanh ghi: nhu cac thu tuc duoc goi
# Khung 8 byte: 4 = $ra, 0 = dau '+' hoac '-' 
sum:
        addi  $sp, $sp, -8
        sw    $ra, 4($sp)
        jal   factor
s_loop:
        jal   peek
        li    $t0, '+'
        beq   $v0, $t0, s_op
        li    $t0, '-'
        bne   $v0, $t0, s_done
s_op:
        sw    $v0, 0($sp)       # nho dau
        addi  $s0, $s0, 1       # doc qua dau
        jal   factor            # toan hang ben phai
        lw    $a0, 0($sp)
        jal   gen_op            # tinh ngay -> ket hop trai
        j     s_loop
s_done:
        lw    $ra, 4($sp)
        addi  $sp, $sp, 8
        jr    $ra

# factor: factor -> number | var | '(' expr ')'
# Tra ve  : ma cua factor da sinh; gia tri nam o TR(d-1)
# Loi     : E1 (ky tu sai, thieu ')'), E2 (so > 32767), E3
# Thanh ghi: $t0-$t3 va nhu cac thu tuc duoc goi; khung 4 byte: 0 = $ra
factor:
        addi  $sp, $sp, -4
        sw    $ra, 0($sp)
        jal   peek              # v0 = ky tu dau cua factor
        li    $t0, '('
        beq   $v0, $t0, f_paren
        li    $t0, '0'
        blt   $v0, $t0, f_var
        li    $t0, '9'
        bgt   $v0, $t0, f_var

        jal   need_reg          # --- so: E3 neu da het thanh ghi tam
        move  $t3, $s0          # t3 = vi tri chu so dau (cot cua E2)
        li    $t1, 0            # n = 0
f_digit:
        lb    $t2, 0($s0)
        li    $t0, '0'
        blt   $t2, $t0, f_num_end
        li    $t0, '9'
        bgt   $t2, $t0, f_num_end
        addi  $t2, $t2, -48     # gia tri chu so = ASCII - 48
        sll   $t0, $t1, 3       # n * 8
        sll   $t1, $t1, 1       # n * 2
        add   $t1, $t1, $t0     # n * 10
        add   $t1, $t1, $t2     # n = n * 10 + chu so
        addi  $s0, $s0, 1       # doc qua chu so
        li    $t0, 32767
        ble   $t1, $t0, f_digit # kiem tra ngay sau moi chu so
        li    $a0, 2            # E2 tai chu so dau cua so
        move  $a1, $t3
        j     compile_error
f_num_end:
        move  $a0, $t1
        jal   gen_const
        j     f_done

f_var:                          # --- bien: a..h
        li    $t0, 'a'
        blt   $v0, $t0, f_e1
        li    $t0, 'h'
        bgt   $v0, $t0, f_e1
        jal   need_reg          # E3 neu da het thanh ghi tam
        lb    $a0, 0($s0)
        addi  $a0, $a0, -97     # k = ky tu - 'a'
        addi  $s0, $s0, 1       # doc qua ten bien
        jal   gen_var
        j     f_done

f_paren:                        # --- '(' expr ')'
        addi  $s0, $s0, 1       # doc qua '('
        jal   expr              # de quy
        jal   peek
        li    $t0, ')'
        bne   $v0, $t0, f_e1    # thieu ')'
        addi  $s0, $s0, 1       # doc qua ')'
f_done:
        lw    $ra, 0($sp)
        addi  $sp, $sp, 4
        jr    $ra
f_e1:
        li    $a0, 1            # E1 tai ky tu dang xet
        move  $a1, $s0
        j     compile_error

# need_reg: bao E3 neu da dung du 8 thanh ghi tam (d = 8)
# Tham so : khong co ($s0 dang tro vao ky tu dau cua toan hang)
# Tra ve  : khong co (neu loi thi khong tro ve, nhay toi compile_error)
# Thanh ghi: $t0 (thu tuc la)
need_reg:
        li    $t0, 8
        beq   $s2, $t0, nr_e3
        jr    $ra
nr_e3:
        li    $a0, 3
        move  $a1, $s0
        j     compile_error

# gen_* GIA: chi in ra thu nhan duoc va cap nhat d
# gen_const (gia): in n va dau cach; d = d + 1
# Tham so : $a0 = n      Thanh ghi: $a0, $v0, $s2
gen_const:
        li    $v0, 1
        syscall
        addi  $s2, $s2, 1
        j     print_space

# gen_var (gia): in ten bien ('a' + k) va dau cach; d = d + 1
# Tham so : $a0 = k  Thanh ghi: $a0, $v0, $s2
gen_var:
        addi  $a0, $a0, 'a'
        li    $v0, 11
        syscall
        addi  $s2, $s2, 1
        j     print_space

# gen_op (gia): in ky tu phep toan va dau cach; d = d - 1
# Tham so : $a0 = ky tu  Thanh ghi: $a0, $v0, $s2
gen_op:
        li    $v0, 11
        syscall
        addi  $s2, $s2, -1
        j     print_space

# print_space: in mot dau cach roi tro ve noi goi gen_* (nho $ra chua doi)
# Thanh ghi: $a0, $v0
print_space:
        li    $a0, ' '
        li    $v0, 11
        syscall
        jr    $ra
