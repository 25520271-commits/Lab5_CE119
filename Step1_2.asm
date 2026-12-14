# CE119 - LAB 05 - Buoc 1.2: bo ma hoa lenh enc_r, enc_i va emit
# Nhom: <so nhom>   m = 3, OP(m) = '<' (slt), TR(d) = 15 - d
# Main goi enc_r / enc_i voi tham so cua Bang 10, ghi ket qua bang emit
# vao vung code roi in tung lenh dang hexa (syscall 34).
# Doi chieu: cuoi file co nhan ref chua dung 4 lenh cua Bang 10 de xem
# cot Code trong cua so Text Segment cua MARS (khong bao gio duoc chay).
#
# Thanh ghi danh rieng (giong ban cuoi):
#   $s1 = vi tri ghi ma (dia chi word ke tiep trong vung code)

        .data
vars:   .word 13, 25, 3, 97, 0, 0, 0, 0     # a, b, c, d, e, f, g, h (m = 3)
code:   .space 512                          # vung chua ma may, toi da 128 lenh
nl:     .asciiz "\n"

        .text
        .globl main
main:
        la    $s1, code         # vi tri ghi = dau vung code

        # add $t0, $t1, $t2 : rs = 9, rt = 10, rd = 8, funct = 0x20
        li    $a0, 9
        li    $a1, 10
        li    $a2, 8
        li    $a3, 0x20
        jal   enc_r
        move  $a0, $v0
        jal   emit

        # lw $t1, 20($a0) : op = 35, rs = 4 ($a0), rt = 9 ($t1), imm = 20
        li    $a0, 35
        li    $a1, 4
        li    $a2, 9
        li    $a3, 20
        jal   enc_i
        move  $a0, $v0
        jal   emit

        # addi $t0, $t0, -3 : op = 8, rs = 8, rt = 8, imm = -3
        li    $a0, 8
        li    $a1, 8
        li    $a2, 8
        li    $a3, -3
        jal   enc_i
        move  $a0, $v0
        jal   emit

        # jr $ra : rs = 31, rt = 0, rd = 0, funct = 0x08
        li    $a0, 31
        li    $a1, 0
        li    $a2, 0
        li    $a3, 0x08
        jal   enc_r
        move  $a0, $v0
        jal   emit

        # in 4 lenh vua ghi, moi lenh mot dong
        la    $s0, code         # s0 = con tro doc
m_print:
        beq   $s0, $s1, m_exit  # doc toi vi tri ghi thi dung
        lw    $a0, 0($s0)
        li    $v0, 34           # in so nguyen dang hexa
        syscall
        li    $v0, 4
        la    $a0, nl
        syscall
        addi  $s0, $s0, 4
        j     m_print
m_exit:
        li    $v0, 10
        syscall

# Cac lenh doi chieu: xem cot Code o Text Segment (khong duoc chay)
ref:    add   $t0, $t1, $t2
        lw    $t1, 20($a0)
        addi  $t0, $t0, -3
        jr    $ra

# ---------------------------------------------------------------
# enc_r: ghep lenh dinh dang R (op = 0, shamt = 0)
# Tham so : $a0 = rs, $a1 = rt, $a2 = rd, $a3 = funct
# Tra ve  : $v0 = ma may 32 bit
#           = (rs << 21) | (rt << 16) | (rd << 11) | funct
# Thanh ghi: $v0, $t0 (thu tuc la)
enc_r:
        sll   $v0, $a0, 21      # rs vao bit 25..21
        sll   $t0, $a1, 16      # rt vao bit 20..16
        or    $v0, $v0, $t0
        sll   $t0, $a2, 11      # rd vao bit 15..11
        or    $v0, $v0, $t0
        or    $v0, $v0, $a3     # funct o bit 5..0
        jr    $ra

# enc_i: ghep lenh dinh dang I
# Tham so : $a0 = op, $a1 = rs, $a2 = rt, $a3 = immediate (co the am)
# Tra ve  : $v0 = (op << 26) | (rs << 21) | (rt << 16) | (imm & 0xFFFF)
# Thanh ghi: $v0, $t0 (thu tuc la)
enc_i:
        sll   $v0, $a0, 26      # op vao bit 31..26
        sll   $t0, $a1, 21      # rs vao bit 25..21
        or    $v0, $v0, $t0
        sll   $t0, $a2, 16      # rt vao bit 20..16
        or    $v0, $v0, $t0
        andi  $t0, $a3, 0xFFFF  # chi giu 16 bit thap (so am: bo 16 bit 1 o tren)
        or    $v0, $v0, $t0
        jr    $ra

# emit: ghi mot lenh vao vi tri ke tiep cua vung code
# Tham so : $a0 = lenh 32 bit
# Tra ve  : khong co; $s1 tang 4
# Thanh ghi: $s1 (thanh ghi danh rieng: vi tri ghi ma)
emit:
        sw    $a0, 0($s1)       # ghi lenh
        addi  $s1, $s1, 4       # vi tri ghi tien len 1 word
        jr    $ra
