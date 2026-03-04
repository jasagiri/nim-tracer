# nim-tracer 🚀

A real-time backtrace and variable value tracer for Nim, inspired by Ruby's [lumitrace](https://zenn.dev/ko1/articles/0b747b085a925d).

---

## English Documentation

### 🌟 Key Features

- **Zero-Code Instrumentation (Macro-based)**: Automatically record values of every expression without manual `echo` statements.
- **Real-time Backtrace**: Peek into a running Nim process from an external viewer via shared memory (`mmap`).
- **Inline Value Visualization**: See variable values directly next to your source code in the terminal (`#=> value`).
- **Hit Counters (🔎)**: Track how many times each line is executed to identify hot paths or dead code.
- **AI-Assisted Debugging**: Export execution traces to JSON and analyze them using **Ollama** (`qwen3.5-9b:latest`).
- **VCS Awareness**: Built-in support for **Git** and **Jujutsu (`jj`)** to focus on changed lines.

---

### 📖 Tutorial & Usage Guide

#### 1. Installation & Setup
Clone the repository and compile the core tools:
```bash
nim c src/viewer.nim
nim c src/ai_agent.nim
nim c src/nimtrace_cli.nim
```

#### 2. Basic Usage: Instrumentation
To trace your code, import `nimtracer` and use the `{.trace.}` (for procs) and `traceBlock` (for expressions) macros.

```nim
import nimtracer, os

# 1. Initialize shared memory
setup()
# 2. Register cleanup to remove SHM files on exit
addQuitProc(cleanup)

proc calculate(n: int) {.trace.} =
  # 3. Wrap your code in traceBlock to record assignments and expressions
  traceBlock:
    var x = n * 2
    var y = x + 10
    for i in 1..5:
      var z = y * i
      echo "z: ", z
      sleep(100)

calculate(10)
```

#### 3. Real-time Viewing (Live Mode)
Run your program, then in another terminal window, use the `viewer` to see the stack and values in real-time:
```bash
# Get PID of your running program (e.g., 1234)
./src/viewer 1234 -w
```
**Output Example:**
```text
--- Backtrace (PID: 1234, Depth: 1) ---
#0 calculate at my_script.nim:6

--- Source: my_script.nim ---
> 🔎  8 |     var x = n * 2 #=> 20
  🔎 10 |     var y = x + 10 #=> 30
  🔎 12 |       var z = y * i #=> 90 (3 hits)
```

#### 4. AI-Assisted Debugging
If your code has a bug or logic error, export the trace and let the AI analyze it.
```bash
# In your code, call dumpToJson at the end
dumpToJson("trace.json")

# Then run the AI agent (requires Ollama with qwen3.5-9b:latest)
./src/ai_agent trace.json
```
The AI will analyze the source code alongside the actual recorded values to pinpoint the bug.

---

## 日本語ドキュメント

### 🌟 主な機能

- **ゼロ・コード・インストルメンテーション**: マクロを利用して、手動の `echo` なしですべての式の値を自動記録します。
- **リアルタイム・バックトレース**: 共有メモリ (`mmap`) を介して、実行中のプロセスを外部から覗き見ることができます。
- **インライン変数可視化**: ターミナル上でソースコードの横に変数の値を表示します (`#=> 値`)。
- **ヒットカウンター (🔎)**: 各行の実行回数を追跡し、実行パスやデッドコードを可視化します。
- **AI 連携デバッグ**: トレースを JSON 出力し、**Ollama** (`qwen3.5-9b:latest`) でバグ解析や改善提案を行います。
- **VCS 連携**: **Git** および **Jujutsu (`jj`)** をサポート。

---

### 📖 チュートリアル & 使い方

#### 1. セットアップ
リポジトリをクローンし、主要ツールをコンパイルします：
```bash
nim c src/viewer.nim
nim c src/ai_agent.nim
nim c src/nimtrace_cli.nim
```

#### 2. 基本：コードへの組み込み
`nimtracer` をインポートし、`{.trace.}` と `traceBlock` マクロを使用します。

```nim
import nimtracer, os

# 1. 共有メモリの初期化
setup()
# 2. 終了時のクリーンアップを登録
addQuitProc(cleanup)

proc calculate(n: int) {.trace.} =
  # 3. traceBlock で式の値を自動記録
  traceBlock:
    var x = n * 2
    var y = x + 10
    for i in 1..5:
      var z = y * i
      echo "z: ", z
      sleep(100)

calculate(10)
```

#### 3. リアルタイム表示 (ライブモード)
プログラムを実行中に、別のターミナルから `viewer` を使って状態を確認します：
```bash
# 実行中プロセスのPIDを指定（例: 1234）
./src/viewer 1234 -w
```
**表示例:**
```text
--- Backtrace (PID: 1234, Depth: 1) ---
#0 calculate at my_script.nim:6

--- Source: my_script.nim ---
> 🔎  8 |     var x = n * 2 #=> 20
  🔎 10 |     var y = x + 10 #=> 30
  🔎 12 |       var z = y * i #=> 90 (3 hits)
```

#### 4. AI 連携デバッグ
バグの疑いがある場合、トレースを出力して AI に解析させます。
```bash
# コードの最後で dumpToJson を呼び出す
dumpToJson("trace.json")

# AIエージェントを実行 (Ollama と qwen3.5-9b:latest が必要)
./src/ai_agent trace.json
```
AI はソースコードと実際の実行時の値を照らし合わせ、バグの箇所を日本語で具体的に指摘します。

---

## 📄 License
MIT
