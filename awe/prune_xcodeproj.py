#!/usr/bin/env python3
"""Drops RevenueCat.xcodeproj entries for files that no longer exist, so the project still opens and builds.

  awe/prune_xcodeproj.py
"""
import pathlib
import re
import subprocess

root = pathlib.Path(__file__).resolve().parent.parent
project = root / "RevenueCat.xcodeproj" / "project.pbxproj"
text = project.read_text()

paths, parents = {}, {}
for match in re.finditer(r"^\t\t([0-9A-Za-z_]{16,32}) /\* .*? \*/ = \{isa = PBXFileReference;.*?path = (\"[^\"]+\"|[^;]+);", text, re.M):
    paths[match.group(1)] = (match.group(2).strip('"'), True)
for match in re.finditer(r"^\t\t([0-9A-Za-z_]{16,32})(?: /\* .*? \*/)? = \{\n\t\t\tisa = (?:PBXGroup|PBXVariantGroup);\n(.*?)^\t\t\};", text, re.M | re.S):
    path = re.search(r"^\t\t\tpath = (\"[^\"]+\"|[^;]+);", match.group(2), re.M)
    paths[match.group(1)] = (path.group(1).strip('"') if path else "", False)
    for child in re.findall(r"^\t\t\t\t([0-9A-Za-z_]{16,32})", match.group(2), re.M):
        parents[child] = match.group(1)


def full_path(identifier):
    parts = []
    while identifier in paths:
        if paths[identifier][0]:
            parts.append(paths[identifier][0])
        identifier = parents.get(identifier)
    return root.joinpath(*reversed(parts))


# Group paths don't always resolve (name-only groups, other source trees), so a reference only goes when git agrees
# its file was deleted, or when its name matches a deleted file and no file of that name is left anywhere.
deleted = {root / path for path in subprocess.run(
    ["git", "diff", "--name-only", "--diff-filter=D", "351a5a8d3"], cwd=root, capture_output=True, text=True
).stdout.split("\n") if path}
deleted_names = {path.name for path in deleted}
remaining_names = {path.name for folder in ("Sources", "Tests", "RevenueCatUI", "LocalReceiptParsing", "Projects", "Examples")
                   for path in (root / folder).rglob("*.*")}
gone = {identifier for identifier, (path, is_file) in paths.items()
        if is_file and (full_path(identifier) in deleted
                        or pathlib.Path(path).name in deleted_names - remaining_names)}
build_files = {match.group(1) for match in re.finditer(r"^\t\t([0-9A-Za-z_]{16,32}) /\* .+? \*/ = \{isa = PBXBuildFile; fileRef = ([0-9A-Za-z_]{16,32})", text, re.M)
               if match.group(2) in gone}
dropped = gone | build_files
lines = [line for line in text.split("\n")
         if not (re.match(r"\t+([0-9A-Za-z_]{16,32}) ", line) and re.match(r"\t+([0-9A-Za-z_]{16,32}) ", line).group(1) in dropped)]
text = "\n".join(lines)

# The unit test bundle only links RevenueCatUI for a few paywall tests, which are gone.
proxy = re.search(r"^\t\t(\w+) /\* PBXContainerItemProxy \*/ = \{[^}]*?remoteInfo = RevenueCatUI;[^}]*?\};\n", text, re.M | re.S)
if proxy:
    dependency = re.search(r"^\t\t(\w+) /\* PBXTargetDependency \*/ = \{[^}]*?targetProxy = " + proxy.group(1) + r"[^}]*?\};\n",
                           text, re.M | re.S)
    text = text.replace(dependency.group(0), "").replace(proxy.group(0), "")
    text = re.sub(r"^\t+" + dependency.group(1) + r" /\* PBXTargetDependency \*/,\n", "", text, flags=re.M)
    text = re.sub(r"^\t+\w+ /\* RevenueCatUI\.framework in Frameworks \*/.*\n", "", text, flags=re.M)
project.write_text(text)
print(f"removed {len(gone)} file references and {len(build_files)} build entries")
