# -*- coding: utf-8 -*-
"""Kiểm tra tĩnh mã Lua của Auto (game dùng Lua 5.0.1).
Chỉ dùng thư viện chuẩn Python 3. Chạy: python -I tests/static/lua_lint.py [thư mục Auto]
Phần 1 (LỖI, thoát mã 1): quy tắc Lua 5.0 trong CLAUDE.md mục 4, biến cục bộ dùng trước khi khai báo,
        gọi Module.Ham không tồn tại, gán đè hàm cùng tên.
Phần 2 (THỪA): hàm/biến không còn chỗ dùng. Có trong danh sách giữ lại (KEEP) thì không tính.
"""
import os, re, sys, collections

KW = set("and break do else elseif end false for function if in local nil not or repeat return then true until while".split())
TOK = re.compile(r'''
 (?P<ws>\s+)|(?P<lc>--\[\[.*?\]\])|(?P<c>--[^\n]*)|(?P<ls>\[\[.*?\]\])
 |(?P<s>"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*')
 |(?P<n>0[xX][0-9a-fA-F]+|\d+\.?\d*(?:[eE][+-]?\d+)?|\.\d+)
 |(?P<id>[A-Za-z_][A-Za-z_0-9]*)|(?P<op>\.\.\.|\.\.|==|~=|<=|>=|[-+*/^=<>(){}\[\];:,.#%])
''', re.X | re.S)


class LuaError(Exception):
    pass


def lex(src, name):
    i, line, out = 0, 1, []
    while i < len(src):
        m = TOK.match(src, i)
        if not m:
            raise LuaError("%s:%d: ky tu la %r" % (name, line, src[i:i + 10]))
        k, t = m.lastgroup, m.group()
        if k not in ("ws", "lc", "c"):
            if k == "id" and t in KW:
                k = "kw"
            out.append((k, t, line))
        line += t.count("\n")
        i = m.end()
    out.append(("eof", "", line))
    return out


class Var(object):
    __slots__ = ("name", "line", "kind", "reads", "writes", "depth")

    def __init__(self, name, line, kind):
        self.name, self.line, self.kind, self.reads, self.writes = name, line, kind, 0, 0


class Parser(object):
    """Phân tích cú pháp + phạm vi biến. Ghi: vars cục bộ, đọc/ghi toàn cục, chuỗi A.b được đọc/ghi/khai báo."""

    def __init__(self, src, name):
        self.t, self.i, self.name = lex(src, name), 0, name
        self.scopes, self.vars = [], []
        self.greads, self.gwrites = collections.defaultdict(list), collections.defaultdict(list)
        self.freads, self.fwrites, self.fdefs, self.calls = [], [], [], []
        self.alias = {}
        self.issues = []
        self.push(); self.block(); self.pop()
        if self.k() != "eof":
            self.err("thua '%s'" % self.v())

    # token
    def k(self): return self.t[self.i][0]
    def v(self): return self.t[self.i][1]
    def ln(self): return self.t[self.i][2]
    def nx(self): self.i += 1; return self.t[self.i - 1]
    def isv(self, s): return self.v() == s and self.k() in ("kw", "op")
    def err(self, m): raise LuaError("%s:%d: %s" % (self.name, self.ln(), m))
    def eat(self, s):
        if not self.isv(s): self.err("can '%s', gap '%s'" % (s, self.v()))
        return self.nx()
    def opt(self, s):
        if self.isv(s): self.nx(); return True
        return False
    def ident(self):
        if self.k() != "id": self.err("can ten, gap '%s'" % self.v())
        return self.nx()

    # scope
    def push(self): self.scopes.append({})
    def pop(self): self.scopes.pop()
    def decl(self, name, line, kind):
        v = Var(name, line, kind); self.scopes[-1][name] = v; self.vars.append(v); return v
    def find(self, name):
        for s in reversed(self.scopes):
            if name in s: return s[name]
        return None
    def read(self, name, line):
        v = self.find(name)
        if v: v.reads += 1
        else: self.greads[name].append(line)
    def write(self, name, line):
        v = self.find(name)
        if v: v.writes += 1
        else: self.gwrites[name].append(line)

    def block(self):
        while not (self.k() == "eof" or (self.k() == "kw" and self.v() in ("end", "else", "elseif", "until"))):
            last = self.isv("return") or self.isv("break")
            self.stat(); self.opt(";")
            if last: break

    def body(self, selfarg, line):
        self.push()
        if selfarg: self.decl("self", line, "param").reads += 1
        self.eat("(")
        if not self.isv(")"):
            while True:
                if self.isv("..."):
                    self.issues.append((self.ln(), "L50", "dung '...'")); self.nx(); break
                t = self.ident(); self.decl(t[1], t[2], "param")
                if not self.opt(","): break
        self.eat(")"); self.block(); self.eat("end"); self.pop()

    def stat(self):
        if self.k() == "kw":
            v, line = self.v(), self.ln()
            if v == "if":
                self.nx(); self.exp(); self.eat("then"); self.push(); self.block(); self.pop()
                while self.isv("elseif"):
                    self.nx(); self.exp(); self.eat("then"); self.push(); self.block(); self.pop()
                if self.opt("else"): self.push(); self.block(); self.pop()
                self.eat("end"); return
            if v == "while":
                self.nx(); self.exp(); self.eat("do"); self.push(); self.block(); self.pop(); self.eat("end"); return
            if v == "do":
                self.nx(); self.push(); self.block(); self.pop(); self.eat("end"); return
            if v == "repeat":
                self.nx(); self.push(); self.block(); self.eat("until"); self.exp(); self.pop(); return
            if v == "for":
                self.nx(); names = [self.ident()]
                if self.opt("="):
                    self.exp(); self.eat(","); self.exp()
                    if self.opt(","): self.exp()
                else:
                    while self.opt(","): names.append(self.ident())
                    self.eat("in"); self.exps()
                self.eat("do"); self.push()
                for t in names: self.decl(t[1], t[2], "for")
                self.block(); self.pop(); self.eat("end"); return
            if v == "function":
                self.nx(); t = self.ident(); path = [t[1]]; meth = False
                while self.isv(".") or self.isv(":"):
                    meth = self.v() == ":"; self.nx(); path.append(self.ident()[1])
                if len(path) == 1: self.write(path[0], line)
                else:
                    self.read(path[0], line); self.fdefs.append((".".join(path), line)); 
                self.body(meth, line); return
            if v == "local":
                self.nx()
                if self.opt("function"):
                    t = self.ident(); self.decl(t[1], t[2], "lfunc"); self.body(False, line); return
                names = [self.ident()]
                while self.opt(","): names.append(self.ident())
                kind = "local"
                if self.opt("="):
                    if self.isv("function"): kind = "lfunc"
                    self.exps()
                for t in names: self.decl(t[1], t[2], kind)
                return
            if v == "return":
                self.nx()
                if not (self.k() == "eof" or self.isv(";") or (self.k() == "kw" and self.v() in ("end", "else", "elseif", "until"))):
                    self.exps()
                return
            if v == "break": self.nx(); return
            if v not in ("nil", "true", "false", "not"): self.err("khong hieu '%s'" % v)
        # gán hoặc gọi
        targets = [self.suffixed(True)]
        if self.isv("=") or self.isv(","):
            while self.opt(","): targets.append(self.suffixed(True))
            self.eat("="); isf = self.isv("function"); self.exps()
            for kind, path, line in targets:
                if kind == "call": self.err("gan vao loi goi")
                if kind == "name": self.write(path, line)
                elif kind == "field" and path:
                    (self.fdefs if isf else self.fwrites).append((path, line))
        elif targets[0][0] != "call":
            self.err("cau lenh khong hop le gan '%s'" % self.v())

    def exps(self):
        self.exp()
        while self.opt(","): self.exp()

    BIN = {"or": 1, "and": 2, "<": 3, ">": 3, "<=": 3, ">=": 3, "~=": 3, "==": 3, "..": 4, "+": 5, "-": 5, "*": 6, "/": 6, "%": 6, "^": 8}

    def exp(self, lim=0):
        if self.isv("not") or self.isv("-") or self.isv("#"):
            if self.isv("#"): self.issues.append((self.ln(), "L50", "dung toan tu '#'"))
            self.nx(); self.exp(7)
        else: self.simple()
        while self.k() in ("op", "kw") and self.v() in self.BIN and self.BIN[self.v()] > lim:
            op = self.v()
            if op == "%": self.issues.append((self.ln(), "L50", "dung toan tu '%'"))
            p = self.BIN[op]; self.nx(); self.exp(p - 1 if op in ("..", "^") else p)

    def simple(self):
        k, v, line = self.t[self.i]
        if k in ("n", "s", "ls") or v in ("nil", "true", "false"):
            self.nx(); return
        if v == "...": self.issues.append((line, "L50", "dung '...'")); self.nx(); return
        if v == "{" and k == "op": self.table(); return
        if v == "function" and k == "kw": self.nx(); self.body(False, line); return
        self.suffixed(False)

    def table(self):
        self.eat("{")
        while not self.isv("}"):
            if self.k() == "id" and self.t[self.i + 1][1] == "=" and self.t[self.i + 1][0] == "op":
                self.nx(); self.nx(); self.exp()
            elif self.isv("["):
                self.nx(); self.exp(); self.eat("]"); self.eat("="); self.exp()
            else: self.exp()
            if not (self.opt(",") or self.opt(";")): break
        self.eat("}")

    def suffixed(self, stat):
        """Trả (loại, đường dẫn, dòng). Đích gán cuối cùng không tính là đọc."""
        line = self.ln()
        if self.opt("("):
            self.exp(); self.eat(")"); kind, path = "exp", None; base = None
        else:
            t = self.ident(); kind, path, base = "name", t[1], t
            if t[1] == "L" and self.isv("["): self.issues.append((t[2], "L50", "bien ten L theo sau la '['"))
        counted = base is None
        def countbase():
            self.read(base[1], base[2])
        while True:
            if self.k() == "op" and self.v() == ".":
                if not counted: countbase(); counted = True
                elif kind == "field" and path: self.freads.append((path, line))
                self.nx(); f = self.ident()[1]
                path = (path + "." + f) if path else None; kind = "field"; line = self.ln()
            elif self.isv("["):
                if not counted: countbase(); counted = True
                elif kind == "field" and path: self.freads.append((path, line))
                self.nx(); self.exp(); self.eat("]"); kind, path = "index", None
            elif self.isv(":"):
                if not counted: countbase(); counted = True
                elif kind == "field" and path: self.freads.append((path, line))
                self.nx(); m = self.ident(); 
                if m[1] in ("gsub", "sub", "find", "format", "len", "lower", "upper", "gmatch", "match", "rep", "byte"):
                    self.issues.append((m[2], "L50", "goi phuong thuc chuoi s:%s()" % m[1]))
                self.args(); kind, path = "call", None
            elif self.isv("(") or self.isv("{") or self.k() in ("s", "ls"):
                if self.isv("(") and False: pass
                if not counted: countbase(); counted = True
                elif kind == "field" and path:
                    self.freads.append((path, line)); self.calls.append((path, line))
                    if path in ("string.gmatch", "string.match", "table.unpack", "string.reverse", "table.maxn", "math.huge", "math.fmod"):
                        self.issues.append((line, "L50", "Lua 5.0 khong co %s" % path))
                self.args(); kind, path = "call", None
            else: break
        if not stat or kind == "call":
            if not counted: countbase()
            elif kind == "field" and path: self.freads.append((path, line))
            return (kind, path, line)
        # đích gán: xem có phải thật sự gán
        if not (self.isv("=") or self.isv(",")):
            if not counted: countbase()
        return (kind, path, line)

    def args(self):
        if self.k() in ("s", "ls"): self.nx(); return
        if self.isv("{"): self.table(); return
        self.eat("(")
        if not self.isv(")"): self.exps()
        self.eat(")")


def read(p):
    with open(p, "rb") as f: b = f.read()
    return (b[3:] if b[:3] == b"\xef\xbb\xbf" else b).decode("utf-8", "replace")


def load(root):
    files = {}
    for d, _, fs in os.walk(os.path.join(root, "lua")):
        for f in sorted(fs):
            if f.endswith(".lua"):
                p = os.path.join(d, f); files[os.path.relpath(p, root).replace("\\", "/")] = read(p)
    cs = {}
    for d, _, fs in os.walk(os.path.join(root, "src")):
        for f in fs:
            if f.endswith((".cs", ".cpp")):
                p = os.path.join(d, f); cs[os.path.relpath(p, root).replace("\\", "/")] = read(p)
    return files, cs


def keep_list(root):
    p = os.path.join(root, "tests", "static", "giu_lai.txt"); s = set()
    if os.path.exists(p):
        for l in read(p).splitlines():
            l = l.split("#")[0].strip()
            if l: s.add(l)
    return s


def strip_comments(src):
    return "".join(m.group() if m.lastgroup not in ("lc", "c") else " " for m in TOK.finditer(src))


def main():
    root = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
    files, cs = load(root); keep = keep_list(root)
    errs, dead, ps = [], [], {}
    for n, s in files.items():
        try: ps[n] = Parser(s, n)
        except LuaError as e: errs.append("CUPHAP %s" % e)
    for n, p in ps.items():
        for ln, code, msg in p.issues: errs.append("%s %s:%d: %s" % (code, n, ln, msg))
    # từ xuất hiện ở mọi nơi (Lua bỏ chú thích, gồm cả trong chuỗi; C#/C++ nguyên văn bỏ dòng //)
    words = collections.Counter()
    for s in files.values(): words.update(re.findall(r"[A-Za-z_]\w*", strip_comments(s)))
    csw = collections.Counter()
    for s in cs.values(): csw.update(re.findall(r"[A-Za-z_]\w*", re.sub(r"(?m)^\s*//.*$", "", s)))
    # biến cục bộ
    for n, p in ps.items():
        for v in p.vars:
            if v.reads == 0 and v.kind in ("local", "lfunc") and not v.name.startswith("_") and v.name != "arg":
                key = "%s:%s" % (n, v.name)
                if key not in keep:
                    dead.append("%s %s:%d: %s%s" % ("HAM-CB" if v.kind == "lfunc" else "BIEN-CB", n, v.line, v.name, " (chi ghi)" if v.writes else ""))
        # cục bộ mức file gọi trước khi khai báo -> thành đọc toàn cục
        tops = {}
        for v in p.vars:
            if v.kind == "lfunc": tops.setdefault(v.name, v)
        for g, lines in p.greads.items():
            if g in tops and g not in p.gwrites:
                for ln in lines:
                    if ln < tops[g].line: errs.append("THUTU %s:%d: goi '%s' truoc khi khai bao local (dong %d)" % (n, ln, g, tops[g].line))
    # bảng module
    defs = collections.defaultdict(list)
    for n, p in ps.items():
        for path, ln in p.fdefs: defs[path].append((n, ln))
    for path, ds in defs.items():
        if len(ds) > 1:
            w = " ".join("%s:%d" % d for d in ds)
            if "DUP:" + path not in keep: errs.append("TRUNG %s khai bao %d lan: %s" % (path, len(ds), w))
    mods = set(p.split(".")[0] for p in defs if p.count(".") == 1)
    writes = collections.defaultdict(int)
    for p in ps.values():
        for path, ln in p.fwrites: writes[path] += 1
    # khoá khai trong bảng khởi tạo: tìm theo chữ
    alltext = "\n".join(strip_comments(s) for s in files.values())
    for n, p in ps.items():
        for path, ln in p.calls:
            a = path.split(".")
            if len(a) == 2 and a[0] in mods and path not in defs and not writes.get(path) and "CALL:" + path not in keep:
                errs.append("THIEU %s:%d: goi %s nhung khong co ham nay" % (n, ln, path))
    for path, ds in sorted(defs.items()):
        leaf = path.split(".")[-1]
        if words[leaf] <= len(ds) and csw[leaf] == 0 and path not in keep:
            dead.append("HAM %s:%d: %s" % (ds[0][0], ds[0][1], path))
    # trường module chỉ ghi, không đọc
    for path, c in sorted(writes.items()):
        a = path.split(".")
        if len(a) == 2 and a[0] in mods and path not in keep:
            leaf = a[1]
            total = words[leaf]
            if total <= c and csw[leaf] == 0: dead.append("TRUONG %s (chi ghi, %d cho)" % (path, c))
    # toàn cục gán mà không dùng
    gw = collections.defaultdict(list)
    for n, p in ps.items():
        for g, ls in p.gwrites.items(): gw[g] += [(n, l) for l in ls]
    for g, ls in sorted(gw.items()):
        if words[g] <= len(ls) and csw[g] == 0 and g not in keep: dead.append("TOANCUC %s:%d: %s" % (ls[0][0], ls[0][1], g))
    # hàm Core đăng ký
    for n, s in cs.items():
        for f in re.findall(r'RegisterOne\(L, "(\w+)"', s):
            if words[f] == 0 and csw[f] <= 1 and f not in keep: dead.append("CORE %s: %s khong ai goi" % (n, f))
    core = set(f for s in cs.values() for f in re.findall(r'RegisterOne\(L, "(\w+)"', s))
    if core:
        for f in sorted(w for w in words if w.startswith("KL3D_") and w not in core and "CORE:" + w not in keep):
            errs.append("CORE Lua dung %s nhung Core khong dang ky" % f)
    print("File Lua: %d; loi: %d; thua: %d" % (len(files), len(errs), len(dead)))
    for e in errs: print("LOI  " + e)
    for d in dead: print("THUA " + d)
    return 1 if errs or dead else 0


if __name__ == "__main__":
    try: sys.stdout.reconfigure(encoding="utf-8")
    except Exception: pass
    sys.exit(main())
