import ../src/nimtracer, os

# Setup tracing
setup()
addQuitProc(cleanup)

proc subSubTask() {.trace.} =
  echo "In subSubTask"
  sleep(1000)

proc subTask() {.trace.} =
  echo "In subTask"
  subSubTask()
  sleep(1000)

proc mainTask() {.trace.} =
  echo "In mainTask"
  while true:
    subTask()
    sleep(500)

echo "Starting mainTask. PID: ", getCurrentProcessId()
mainTask()
