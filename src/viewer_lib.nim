import os, posix, strutils, tables, terminal, ./nimtracer

type
  FileReader* = proc(path: string): string

var
  fileReader*: FileReader = proc(p: string): string = readFile(p)

proc renderTrace*(shm: ptr ShmHeader): string =
  if shm.magic != Magic:
    return "Invalid magic number: " & shm.magic.toHex()

  result.add "--- Backtrace (PID: " & $shm.pid & ", Depth: " & $shm.depth & ") ---\n"
  for i in countdown(shm.depth - 1, 0):
    let f = shm.frames[i]
    result.add "#" & $i & " " & toString(f.procName) & " at " & toString(f.file).lastPathPart & ":" & $f.line & "\n"

proc renderInline*(shm: ptr ShmHeader): string =
  var valueMap = initTable[string, Table[int, (string, int)]]()
  for i in 0..<shm.countLastValues:
    let v = shm.lastValues[i]
    let path = toString(v.file).lastPathPart
    if not valueMap.hasKey(path): valueMap[path] = initTable[int, (string, int)]()
    valueMap[path][v.line] = (toString(v.value), v.hitCount)

  var seenFiles = initTable[string, bool]()
  for i in countdown(shm.depth - 1, 0):
    let fullPath = toString(shm.frames[i].file)
    let path = fullPath.lastPathPart
    if seenFiles.hasKey(path): continue
    seenFiles[path] = true

    var content = ""
    try:
      content = fileReader(fullPath)
    except:
      try:
        content = fileReader(path)
      except:
        discard
    
    if content != "":
      let lines = content.splitLines()
      result.add "\n--- Source: " & path & " ---\n"
      let currentLine = shm.frames[i].line
      
      let startLine = max(1, currentLine - 5)
      let endLine = min(lines.len, currentLine + 5)
      
      for ln in startLine..endLine:
        if ln > lines.len: break
        let lineText = lines[ln-1]
        var valSuffix = ""
        var hitPrefix = "  "
        
        if valueMap.hasKey(path) and valueMap[path].hasKey(ln):
          let (val, hits) = valueMap[path][ln]
          valSuffix = " #=> " & val
          hitPrefix = if hits > 0: "🔎" else: "  "
          if hits > 1: valSuffix.add " (" & $hits & " hits)"
        
        if ln == currentLine:
          result.add "> " & hitPrefix & align($ln, 3) & " | " & lineText & valSuffix & "\n"
        else:
          result.add "  " & hitPrefix & align($ln, 3) & " | " & lineText & valSuffix & "\n"
    else:
      # result.add "DEBUG: Failed to read " & fullPath & " or " & path & "\n"
      discard
