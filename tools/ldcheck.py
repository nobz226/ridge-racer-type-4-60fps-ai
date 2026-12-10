import re,subprocess,sys
regs=r'(zero|at|v[01]|a[0-3]|t[0-9]|s[0-7]|k[01]|gp|sp|fp|ra)'
for elf in sys.argv[1:]:
  out=subprocess.run(['mipsel-linux-gnu-objdump','-d',elf],capture_output=True,text=True).stdout
  ins=[]
  for l in out.splitlines():
    m=re.match(r'\s*([0-9a-f]+):\s+[0-9a-f]{8}\s+(\S+)\s*(.*)',l)
    if m: ins.append((m.group(1),m.group(2),m.group(3)))
  for i in range(len(ins)-1):
    a,op,args=ins[i]
    if op in('lw','lh','lhu','lb','lbu'):
      dst=args.split(',')[0]
      cands=[ins[i+1]]
      # branch-target hazards: if load is in a delay slot, the next executed instr may be the target
      if i>0 and ins[i-1][1] in('b','beq','bne','beqz','bnez','blez','bgtz','bltz','bgez','j'):
        t=re.search(r'([0-9a-f]+) <',ins[i-1][2])
        if t:
          for x in ins:
            if x[0]==t.group(1): cands.append(x)
      for c in cands:
        nargs=c[2].split(',')
        srcs=nargs[1:] if c[1] not in('sw','sh','sb','beqz','bnez','blez','bgtz','bltz','bgez','beq','bne') else nargs
        if any(re.search(r'\b%s\b'%dst,x) for x in srcs):
          print(elf,'HAZARD',a,op,args,'->',c[0],c[1],c[2])
print('checked')
