#!/usr/bin/env python3
"""Attributes a linked binary's RevenueCat symbols to the Sources/ directory that declares each type.

  awe/size_by_directory.py <binary>            # unstripped, as awe/measure_size.sh leaves it
"""
import collections
import pathlib
import re
import subprocess
import sys

root = pathlib.Path(__file__).resolve().parent.parent / "Sources"
declared = {}
for source in sorted(root.rglob("*.swift")):
    directory = source.relative_to(root).parts[0]
    for name in re.findall(r"^\s*(?:[\w@()]+\s+)*(?:class|struct|enum|protocol|actor)\s+(\w+)", source.read_text(), re.M):
        declared.setdefault(name, directory)

symbols = []
for line in subprocess.run(["nm", "-n", "-U", sys.argv[1]], capture_output=True, text=True).stdout.splitlines():
    address, kind, name = line.split(" ", 2)
    symbols.append((int(address, 16), name))
demangled = subprocess.run(["xcrun", "swift-demangle"], input="\n".join(name for _, name in symbols),
                           capture_output=True, text=True).stdout.splitlines()

sizes = collections.Counter()
for (address, _), (following, _), name in zip(symbols, symbols[1:], demangled):
    if following - address > 1 << 20:
        continue

    types = re.findall(r"RevenueCat\.(?:\(extension in RevenueCat\):)?(\w+)", name)
    directory = next((declared[candidate] for candidate in types if candidate in declared), None)
    sizes[directory or ("(RevenueCat, undeclared type)" if "RevenueCat" in name else "(not RevenueCat)")] += following - address

for directory, size in sizes.most_common():
    print(f"{size / 1e6:7.3f} MB  {directory}")
print(f"{sum(sizes.values()) / 1e6:7.3f} MB  total")
