# -*- coding: utf-8 -*-
import re, collections, sys
t = open(r'C:\dsh工作区\日常\ERTT_unlocked.sh', encoding='utf-8').read()

pats = {
    'bash [[ ]]': r'\[\[',
    'function kw': r'(?m)^\s*function\s',
    'declare': r'\bdeclare\b',
    'here-string <<<': r'<<<',
    'ansi-c $x27': r"\$'",
    'source': r'(?m)^\s*source\s',
    'brace expand': r'\{[a-zA-Z0-9]+\.\.[a-zA-Z0-9]+\}',
    'array assign': r'(?m)^\s*[A-Za-z_]\w*=\(',
    'echo -e': r'echo -e',
    'printf %q': r'%q',
}
for k, p in pats.items():
    m = re.findall(p, t)
    print('%-18s %3d  %s' % (k, len(m), [x[:30] for x in m[:4]]))

print('CR count      :', t.count('\r'))
print('shebang       :', t.split('\n')[0])
print('total lines   :', t.count(chr(10)) + 1)

cmds = collections.Counter()
for line in t.split('\n'):
    s = line.split('#')[0]
    for m in re.finditer(r'(?<![\w./-])([a-z][a-z0-9_.-]{1,20})\s', s):
        cmds[m.group(1)] += 1
known = set('''iptables ip6tables setprop getprop resetprop ps pgrep ss netstat pidof kill grep sed awk cut tr sort uniq head tail wc cat ls rm mkdir cp mv chmod chown ln touch echo printf read sleep wait exit return local if then else elif fi for while do done case esac function export unset clear date id whoami test expr basename dirname sleep toybox busybox su magisk mount umount pkill nohup sh openssl dd find xargs tee sync umask ulimit trap continue break shift eval exec killall strings base64 md5sum sha1sum'''.split())
ext = {k: v for k, v in cmds.items() if k in known and k not in set('if then else elif fi for while do done case esac function local return exit export unset shift trap continue break wait'.split())}
print('\n-- external command usage --')
for k, v in sorted(ext.items(), key=lambda x: -x[1]):
    print('%-12s %d' % (k, v))
