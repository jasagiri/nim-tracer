import json, os, osproc, strutils, tables

type
  SourceReader* = proc(path: string): string
  CommandExecutor* = proc(cmd: string): (string, int)

var
  sourceReader*: SourceReader = proc(p: string): string = readFile(p)
  cmdExecutor*: CommandExecutor = proc(cmd: string): (string, int) = execCmdEx(cmd)

proc generatePrompt*(jsonPath: string): string =
  let data = parseFile(jsonPath)
  var sourceFiles = initTable[string, string]()
  
  for item in data:
    let path = item["file"].getStr
    if not sourceFiles.hasKey(path):
      if fileExists(path) or sourceReader != nil: 
         try:
           sourceFiles[path] = sourceReader(path)
         except:
           discard

  var prompt = """
あなたはシニアエンジニアです。以下のNimプログラムの実行結果（トレース）とソースコードを分析してください。

### 実行情報 (Execution Trace):
- 各行の最新の値（Last Value）と、その行が何回実行されたか（Hit Count）が記録されています。
- ループ回数が多すぎる、または0回（未実行）の箇所がないか確認してください。

"""
  
  for path, content in sourceFiles:
    prompt.add "### ソースコード: " & path.lastPathPart & "\n"
    prompt.add "```nim\n" & content & "\n```\n\n"

  prompt.add "### 記録された値と実行回数:\n"
  prompt.add "| File | Line | Expression | Last Value | Hit Count |\n"
  prompt.add "| :--- | :--- | :--- | :--- | :--- |\n"
  for item in data:
    prompt.add "| $1 | $2 | $3 | $4 | $5 |\n".format(
      item["file"].getStr.lastPathPart,
      item["line"].getInt,
      item["expression"].getStr,
      item["value"].getStr,
      item.getOrDefault("hitCount").getInt()
    )
  
  prompt.add "\nバグの指摘、パフォーマンスの懸念、またはリファクタリングの提案があれば具体的に日本語で報告してください。"
  return prompt

proc runAgent*(jsonPath: string) =
  let prompt = generatePrompt(jsonPath)
  let promptFile = "ollama_prompt.txt"
  writeFile(promptFile, prompt)
  
  echo "--- Sending enriched prompt to Ollama (qwen3.5-9b:latest) ---"
  let cmd = "ollama run qwen3.5-9b:latest < " & promptFile
  let (output, exitCode) = cmdExecutor(cmd)
  
  if exitCode == 0:
    echo "\n=== AI Analysis Result ===\n"
    echo output
  else:
    echo "Error calling Ollama: ", output

  if fileExists(promptFile): removeFile(promptFile)

when isMainModule:
  if paramCount() < 1:
    echo "Usage: ai_agent <trace.json>"
    quit(1)
  runAgent(paramStr(1))
