import macros, os, posix, json, strutils

const
  MaxFrames* = 128
  MaxLastValues* = 2048
  MaxStrLen* = 256
  Magic* = 0x4E494D5452414345'u64

type
  Frame* = object
    file*: array[MaxStrLen, char]
    line*: int
    procName*: array[MaxStrLen, char]

  LastValue* = object
    file*: array[MaxStrLen, char]
    line*: int
    expr*: array[MaxStrLen, char]
    value*: array[MaxStrLen, char]
    hitCount*: int # 実行回数

  ShmHeader* = object
    magic*: uint64
    pid*: cint
    depth*: int
    frames*: array[MaxFrames, Frame]
    countLastValues*: int
    lastValues*: array[MaxLastValues, LastValue]

var
  shmPtr*: ptr ShmHeader = nil
  shmPath*: string = ""

proc toCharArray*(s: string, a: var array[MaxStrLen, char]) =
  let len = min(s.len, MaxStrLen - 1)
  for i in 0..<len:
    a[i] = s[i]
  if len >= 0: a[len] = '\0'

proc toString*(a: array[MaxStrLen, char]): string =
  result = ""
  for i in 0..<MaxStrLen:
    if a[i] == '\0': break
    result.add(a[i])

proc cleanup*() {.noconv.} =
  if shmPath != "":
    removeFile(shmPath)
    shmPath = ""

proc setup*(shmName: string = "/tmp/nimtrace-" & $getCurrentProcessId()) =
  shmPath = shmName
  onSignal(SIGINT, SIGTERM):
    cleanup()
    quit(1)

  let shmFd = open(shmName.cstring, O_RDWR or O_CREAT or O_TRUNC, 0o666)
  if shmFd == -1: return

  let size = sizeof(ShmHeader)
  discard ftruncate(shmFd, size.Off)
  let p = mmap(nil, size, PROT_READ or PROT_WRITE, MAP_SHARED, shmFd, 0)
  discard close(shmFd)

  if p != cast[pointer](-1):
    shmPtr = cast[ptr ShmHeader](p)
    shmPtr.magic = Magic
    shmPtr.pid = getCurrentProcessId().cint
    shmPtr.depth = 0
    shmPtr.countLastValues = 0

proc updateLastValue*(file: string, line: int, expr: string, value: string) =
  if shmPtr == nil: return
  
  let baseFile = file.lastPathPart
  var targetIdx = -1
  
  for i in 0..<shmPtr.countLastValues:
    if shmPtr.lastValues[i].line == line and toString(shmPtr.lastValues[i].file).lastPathPart == baseFile:
      targetIdx = i
      break
  
  if targetIdx == -1 and shmPtr.countLastValues < MaxLastValues:
    targetIdx = shmPtr.countLastValues
    shmPtr.countLastValues += 1
  
  if targetIdx != -1:
    let v = addr shmPtr.lastValues[targetIdx]
    toCharArray(file, v.file)
    v.line = line
    toCharArray(expr, v.expr)
    toCharArray(value, v.value)
    v.hitCount += 1

proc pushFrame*(file: string, line: int, procName: string) =
  if shmPtr == nil: return
  if shmPtr.depth < MaxFrames:
    let d = shmPtr.depth
    toCharArray(file, shmPtr.frames[d].file)
    shmPtr.frames[d].line = line
    toCharArray(procName, shmPtr.frames[d].procName)
    shmPtr.depth += 1

proc popFrame*() =
  if shmPtr == nil: return
  if shmPtr.depth > 0: shmPtr.depth -= 1

macro trace*(p: untyped): untyped =
  if p.kind notin {nnkProcDef, nnkFuncDef, nnkMethodDef}: return p
  let procName = p.name.repr
  let info = p.lineInfoObj
  let fileName = info.filename
  let line = info.line
  let body = p.body
  p.body = quote do:
    pushFrame(`fileName`, `line`, `procName`)
    try: `body`
    finally: popFrame()
  return p

proc genUpdateCall(file: string, line: int, exprNode: NimNode, id: NimNode): NimNode =
  return newCall(bindSym"updateLastValue", newLit(file), newLit(line), exprNode, newCall(bindSym"$", id))

proc instrument(node: NimNode): NimNode =
  case node.kind
  of nnkAsgn:
    let left = node[0]
    let info = node.lineInfoObj
    result = newStmtList()
    result.add node
    result.add genUpdateCall(info.filename, info.line, left.toStrLit, left)
  of nnkVarSection, nnkLetSection:
    result = newNimNode(node.kind)
    var updates = newStmtList()
    for def in node:
      result.add def
      if def.kind == nnkIdentDefs:
        for i in 0 .. def.len - 3:
          let id = def[i]
          let info = id.lineInfoObj
          updates.add genUpdateCall(info.filename, info.line, id.toStrLit, id)
    return newStmtList(result, updates)
  of nnkStmtList:
    result = newNimNode(nnkStmtList)
    for child in node:
      result.add instrument(child)
  of nnkForStmt:
    result = copyNimNode(node)
    for i in 0 .. node.len - 2:
      result.add node[i]
    result.add instrument(node[^1])
  of nnkWhileStmt:
    result = copyNimNode(node)
    result.add node[0]
    result.add instrument(node[1])
  of nnkBlockStmt, nnkTryStmt, nnkFinally, nnkExceptBranch, nnkIfStmt, nnkIfExpr, nnkElifBranch, nnkElse:
    # Recursively instrument common block structures
    result = copyNimNode(node)
    for i in 0..<node.len:
      result.add instrument(node[i])
  else:
    result = node

macro traceBlock*(body: untyped): untyped =
  return instrument(body)

proc dumpToJson*(filename: string) =
  if shmPtr == nil: return
  var j = newJArray()
  for i in 0..<shmPtr.countLastValues:
    let v = shmPtr.lastValues[i]
    j.add %*{
      "file": toString(v.file),
      "line": v.line,
      "expression": toString(v.expr),
      "value": toString(v.value),
      "hitCount": v.hitCount
    }
  writeFile(filename, $j)
  echo "Trace dumped to: ", filename
