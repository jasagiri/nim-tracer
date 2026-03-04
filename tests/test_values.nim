import ../src/nimtracer, os

setup()
addQuitProc(cleanup)

proc calculate(n: int) {.trace.} =
  traceBlock:
    var x = n * 2
    sleep(500)
    var y = x + 10
    sleep(500)
    for i in 1..20:
      var z = y * i
      echo "z: ", z
      sleep(2000)

echo "PID: ", getCurrentProcessId()
calculate(10)
