	call	m5_dump_reset_stats@PLT
	movsd	.LC3(%rip), %xmm1
	leaq	_ZL1Y(%rip), %rax
	unpcklpd	%xmm1, %xmm1
	.p2align 4,,10
	.p2align 3
.L3:
	movapd	0(%rbp), %xmm0
	addq	$16, %rbp
	addq	$16, %rax
	mulpd	%xmm1, %xmm0
	addpd	-16(%rax), %xmm0
	movaps	%xmm0, -16(%rax)
	cmpq	%r12, %rbp
	jne	.L3
	xorl	%esi, %esi
	xorl	%edi, %edi
	call	m5_dump_reset_stats@PLT
