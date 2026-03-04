import os, posix, strutils, ./viewer_lib

proc main() =
  if paramCount() < 1:
    echo "Usage: viewer <pid> [-w]"
    quit(1)

  var pidStr = paramStr(1)
  let shmName = "/tmp/nimtrace-" & pidStr
  let watch = paramCount() > 1 and paramStr(2) == "-w"

  let fd = open(shmName.cstring, O_RDONLY)
  if fd == -1:
    echo "Error opening shm file: ", shmName
    quit(1)

  let size = sizeof(ShmHeader)
  let p = mmap(nil, size, PROT_READ, MAP_SHARED, fd, 0)
  if p == cast[pointer](-1):
    echo "Error mmapping shm file"
    quit(1)

  let shm = cast[ptr ShmHeader](p)

  if watch:
    while true:
      stdout.write("\x1B[2J\x1B[H")
      echo renderTrace(shm)
      echo renderInline(shm)
      sleep(200)
  else:
    echo renderTrace(shm)
    echo renderInline(shm)

main()
