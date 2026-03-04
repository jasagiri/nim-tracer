import ../src/nimtracer, os

setup()
addQuitProc(cleanup)

proc processData() {.trace.} =
  traceBlock:
    var total = 0
    let items = @[10, 20, 30, 40]
    
    for i in 0..<items.len:
      # BUG: should be total += items[i], but let's make it -= for the test
      total -= items[i] 
      echo "Total: ", total

echo "Running processData with bug..."
processData()
dumpToJson("trace_bug.json")
echo "Done."
