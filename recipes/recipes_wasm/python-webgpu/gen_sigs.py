"""Emit JS (--pre-js) giving every webgpu.h function a wasm signature.

emdawnwebgpu's JS library functions have no __sig, so dlsym() (what cffi uses) cannot
turn them into function pointers.
"""
import re, sys

def clean(path):
    s = open(path).read()
    s = re.sub(r"/\*.*?\*/|//[^\n]*", "", s, flags=re.S)
    types = {}
    for name, value in re.findall(r"typedef\s+([\w ]+?)\s+(WGPU\w+)\s*(?:WGPU_ENUM_ATTRIBUTE\s*)?;", s):
        types[value] = name.split()[0]
    for name in re.findall(r"typedef struct \w+\s*\*\s*(WGPU\w+)", s):
        types[name] = "*"
    for name in re.findall(r"typedef enum (WGPU\w+)", s):
        types[name] = "int"
    for name in re.findall(r"typedef struct (WGPU\w+)\s*\{", s):
        types[name] = "struct"
    return s, types

s, types = clean(sys.argv[1])

def code(decl):
    if "*" in decl:
        return "p"
    t = [w for w in decl.split() if w not in ("const", "WGPU_NULLABLE", "WGPU_EXPORT")][0]
    while t in types:
        t = types[t]
    return {"*": "p", "struct": "p", "size_t": "p", "uint64_t": "j", "int64_t": "j",
            "float": "f", "double": "d", "void": "v"}.get(t, "i")

# Run from preRun: the library functions exist by then, and main() has not started yet.
# (--post-js would be too late: with JSPI, run() only returns once main() is done.)
print('Module["preRun"] = [].concat(Module["preRun"] ?? [], () => {')
for ret, name, args in re.findall(r"WGPU_EXPORT ([\w \*]+?) (wgpu\w+)\((.*?)\) WGPU_FUNCTION_ATTRIBUTE;", s):
    args = [] if args.strip() == "void" else args.split(",")
    sig = "".join(code(a) for a in args)
    words = [w for w in ret.split() if w != "WGPU_NULLABLE"]
    if types.get(words[0]) == "struct":
        sig = "vp" + sig  # struct returned through a hidden pointer
    else:
        sig = code(ret) + sig
    print(f"if (typeof _{name} == 'function') _{name}.sig ??= '{sig}';")
print("});")
