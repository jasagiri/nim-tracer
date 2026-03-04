# nim-tracer Tutorial 📖

This tutorial guides you through the practical usage of `nim-tracer`, from basic setup to advanced AI-assisted debugging.

## 1. Setup

First, compile the core utilities:

```bash
# Viewer for real-time inspection
nim c src/viewer.nim

# AI Agent for Ollama integration
nim c src/ai_agent.nim

# Unified CLI (Experimental)
nim c src/nimtrace_cli.nim
```

## 2. Instrumenting Your Project

To enable tracing, you need to add a few lines to your Nim source code.

### Basic Proc Tracing
Use `{.trace.}` to push/pop the stack frame.

### Expression Tracing
Use `traceBlock` to record variable assignments.

```nim
import nimtracer, os

# Initialize Shared Memory
setup()
# Ensure cleanup on exit (highly recommended)
addQuitProc(cleanup)

proc businessLogic(val: int) {.trace.} =
  traceBlock:
    var multiplier = 2
    var result = val * multiplier
    
    for i in 1..3:
      var loopVal = result + i
      echo "Step ", i, ": ", loopVal

businessLogic(10)
dumpToJson("trace.json") # Optional: for AI analysis later
```

## 3. Real-time Debugging (The "Shadow Stack")

While your program is running, you can "peek" into its state from another terminal.

1. **Start your program.** Note the PID (e.g., `1234`).
2. **Open a new terminal.**
3. **Run the viewer:**
   ```bash
   ./src/viewer 1234 -w
   ```
   The `-w` (watch) flag updates the display automatically every 200ms.

### What you see:
- **🔎 Marker**: Indicates lines that have been executed.
- **#=> Value**: Shows the latest value assigned to that variable.
- **(N hits)**: Shows how many times that line was reached.

## 4. AI-Assisted Debugging with Ollama

If you encounter a logic bug, `nim-tracer` can help an AI understand the context.

1. Ensure **Ollama** is running with the `qwen3.5-9b:latest` model.
2. Produce a trace file in your Nim code using `dumpToJson("trace.json")`.
3. Run the agent:
   ```bash
   ./src/ai_agent trace.json
   ```
4. The agent will read your source code and the execution data, then provide a report on potential bugs.

## 5. VCS Integration (Git & Jujutsu)

`nim-tracer` can detect which lines you've changed.

```bash
# See which lines are currently modified in Git or JJ
./src/nimtrace_cli diff
```

In the future, this information can be used to limit tracing only to modified lines, significantly reducing overhead in large projects.

---

## Tips & Tricks

- **Cleanup**: If your program crashes without cleaning up, you might find stale files in `/tmp/nimtrace-*`. You can manually delete them.
- **Performance**: While `nim-tracer` is designed to be fast, wrapping huge loops in `traceBlock` will add some overhead. Use it selectively on procs you are currently debugging.
