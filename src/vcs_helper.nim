import os, osproc, strutils, terminal

type
  VcsType* = enum
    vcsGit, vcsJujutsu, vcsNone
  
  VcsExecutor* = proc(cmd: string): string

var
  executor*: VcsExecutor = proc(cmd: string): string = execProcess(cmd)

proc detectVcs*(): VcsType =
  if dirExists(".jj"): return vcsJujutsu
  if dirExists(".git"): return vcsGit
  return vcsNone

proc parseDiff*(diffOutput: string): seq[string] =
  var currentFile = ""
  for line in diffOutput.splitLines:
    if line.startsWith("+++ b/"):
      currentFile = expandFilename(line[6..^1])
    elif line.startsWith("@@"):
      # Format: @@ -line,count +line,count @@
      let parts = line.split(' ')
      if parts.len > 2 and parts[2].startsWith("+"):
        let linePart = parts[2][1..^1].split(',')[0]
        result.add currentFile & ":" & linePart

proc getChangedLines*(): seq[string] =
  let vcs = detectVcs()
  var diffOutput = ""
  case vcs
  of vcsGit:
    diffOutput = executor("git diff -U0")
  of vcsJujutsu:
    diffOutput = executor("jj diff --git")
  of vcsNone:
    return @[]
  
  return parseDiff(diffOutput)

proc isLineChanged*(file: string, line: int, changes: seq[string]): bool =
  if changes.len == 0: return true # All lines if no VCS or no changes
  let key = expandFilename(file) & ":" & $line
  return key in changes
