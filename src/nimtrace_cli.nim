import os, osproc, strutils, ./vcs_helper

let help = """
nimtrace - Real-time tracer for Nim (Ruby lumitrace inspired)

Usage:
  nimtrace run <file.nim>    Compile and run with tracing
  nimtrace view <pid> [-w]   View live backtrace and values
  nimtrace diff              Show changed lines in current VCS (Git/JJ)
"""

proc main() =
  if paramCount() == 0:
    echo help
    return

  let cmd = paramStr(1)
  case cmd
  of "run":
    if paramCount() < 2:
      echo "Missing target file"
      return
    let target = paramStr(2)
    let vcs = detectVcs()
    if vcs != vcsNone:
      echo "VCS detected: ", vcs
      let changes = getChangedLines()
      echo "Changed points: ", changes.len
    
    # Simple run: just compile and execute
    let buildCmd = "nim c -d:debug " & target
    if execCmd(buildCmd) == 0:
      let exe = target.changeFileExt("")
      discard execCmd("./" & exe)
  
  of "view":
    if paramCount() < 2:
      echo "Missing PID"
      return
    let pid = paramStr(2)
    let watch = if paramCount() > 2 and paramStr(3) == "-w": "-w" else: ""
    discard execCmd("./src/viewer " & pid & " " & watch)

  of "diff":
    let changes = getChangedLines()
    for c in changes:
      echo c
  
  else:
    echo help

main()
