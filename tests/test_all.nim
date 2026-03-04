import unittest, os, osproc, json, strutils, tables, posix
import ../src/nimtracer, ../src/vcs_helper, ../src/ai_agent, ../src/viewer_lib

suite "nim-tracer test suite":

  test "nimtracer basic tracing":
    setup("/tmp/test-shm")
    
    proc sampleProc() {.trace.} =
      traceBlock:
        var x = 123
        x = 456
    
    sampleProc()
    
    dumpToJson("test_trace.json")
    let j = parseFile("test_trace.json")
    check j.len > 0
    
    var lastXValue = ""
    for item in j:
      if item["expression"].getStr == "x":
        lastXValue = item["value"].getStr
    
    check lastXValue == "456"
    cleanup()
    if fileExists("test_trace.json"): removeFile("test_trace.json")

  test "vcs_helper parsing":
    let diff = """
+++ b/file.nim
@@ -10,1 +10,1 @@
-old
+new
"""
    writeFile("file.nim", "test")
    let changes = parseDiff(diff)
    check changes.len > 0
    check changes[0].endsWith("file.nim:10")
    if fileExists("file.nim"): removeFile("file.nim")
  
  test "vcs_helper getChangedLines mock":
    writeFile("mock.nim", "test")
    vcs_helper.executor = proc(cmd: string): string = "+++ b/mock.nim\n@@ -5,1 +5,1 @@\n+mock"
    createDir(".git")
    let changes = getChangedLines()
    check changes.len > 0
    check changes[0].endsWith("mock.nim:5")
    removeDir(".git")
    if fileExists("mock.nim"): removeFile("mock.nim")
    vcs_helper.executor = proc(cmd: string): string = execProcess(cmd)

  test "ai_agent prompt generation":
    ai_agent.sourceReader = proc(p: string): string = "proc test() = echo 1"
    let traceData = %*[
      {"file": "dummy.nim", "line": 5, "expression": "x", "value": "10", "hitCount": 1}
    ]
    writeFile("test_ai.json", $traceData)
    let prompt = generatePrompt("test_ai.json")
    check "dummy.nim" in prompt
    check "10" in prompt
    if fileExists("test_ai.json"): removeFile("test_ai.json")
    ai_agent.sourceReader = proc(p: string): string = readFile(p)

  test "viewer_lib rendering":
    var shm: ShmHeader
    shm.magic = Magic
    shm.pid = 1234
    shm.depth = 1
    toCharArray("test_proc", shm.frames[0].procName)
    let testPath = "test_all.nim" 
    toCharArray(testPath, shm.frames[0].file)
    shm.frames[0].line = 10
    
    shm.countLastValues = 1
    shm.lastValues[0].line = 10
    toCharArray("tests/test_all.nim", shm.lastValues[0].file) # Different path but same filename
    toCharArray("x", shm.lastValues[0].expr)
    toCharArray("999", shm.lastValues[0].value)
    shm.lastValues[0].hitCount = 1

    let traceOutput = renderTrace(addr shm)
    check "PID: 1234" in traceOutput
    
    viewer_lib.fileReader = proc(p: string): string = "1\n2\n3\n4\n5\n6\n7\n8\n9\nline 10 is here\n11"
    let inlineOutput = renderInline(addr shm)
    echo "DEBUG: inlineOutput follows:"
    echo inlineOutput
    check "Source: test_all.nim" in inlineOutput
    check "line 10 is here" in inlineOutput
    check "#=> 999" in inlineOutput
    viewer_lib.fileReader = proc(p: string): string = readFile(p)

  test "nimtracer cleanup":
    setup("/tmp/test-shm-cleanup")
    check fileExists("/tmp/test-shm-cleanup")
    cleanup()
    check not fileExists("/tmp/test-shm-cleanup")
