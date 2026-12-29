#!/usr/bin/env python3
"""Optional Codex Stop reminder. No writes, shell commands or network calls."""
import json
import os
from pathlib import Path
import re
import sys

# Only use the current turn. Transcript availability and formats vary by host.
def request(event):
    path, turn = event.get("transcript_path"), event.get("turn_id")
    if not path or not turn:
        return ""
    sessions = (Path(os.environ.get("CODEX_HOME") or Path.home()/".codex") / "sessions").resolve()
    file = Path(path).resolve()
    if sessions not in file.parents or file.suffix != ".jsonl" or not file.is_file():
        return ""
    with file.open("rb") as stream:
        stream.seek(max(0, file.stat().st_size - 2**20))
        if stream.tell():
            stream.readline()
        prompt = ""
        for line in reversed(stream.readlines()):
            row = json.loads(line)
            item = row.get("payload", {})
            if row.get("type") == "event_msg" and item.get("type") == "task_started":
                return prompt if item.get("turn_id") == turn else ""
            if row.get("type") == "turn_context" and item.get("turn_id") != turn:
                return ""
            if prompt or row.get("type") != "response_item":
                continue
            if (item.get("type") == "function_call_output"
                    and item.get("namespace") == "codex_app" and item.get("name") == "create_thread"):
                match = re.fullmatch(r"<codex_delegation>\s*<source_thread_id>[0-9a-f-]+</source_thread_id>"
                                     r"\s*<input>(.*)</input>\s*</codex_delegation>", item.get("output", ""), re.S)
                if match:
                    prompt = match.group(1).strip()
            elif item.get("role") == "user":
                prompt = " ".join(c.get("text", "") for c in item.get("content", [])
                                  if c.get("type") == "input_text" and not c.get("text", "").startswith(
                                      ("# AGENTS.md instructions", "<environment_context>", "<hook_prompt "))).strip()
    return ""


def check(event):
    if event.get("hook_event_name") != "Stop" or event.get("stop_hook_active") is not False:
        return
    reply = event.get("last_assistant_message") or ""
    if not reply or re.search(r"等待.{0,6}(批准|确认)|请.{0,5}(选择|确认)|尚未开工|需要你", reply):
        return
    if "节点收尾" in reply and all(re.search(pattern, reply) for pattern in (
            "原单|任务单|主记录|Issue", "日志", "关联|资料", "推送|同步|回执", "清场", "精简")):
        pushed = re.search(r"已(?:提交并)?(?:推送|同步)|(?:推送|同步)(?:成功|完成)", reply)
        verified = re.search(r"(?:逐端|远端|分支|双端|GitHub|Gitee).{0,16}(?:核验|读回|一致|待核实)", reply)
        if not pushed or (verified and "回填" in reply):
            return
    prompt = request(event)
    if prompt == "继续" or re.search(r"只读|只检查|仅检查|(?:暂不|不要|不用|先别|无需)(?:项目|节点)?(?:结尾|收尾|收口|结项|扫尾)|需要做什么|能否|是否|如何|为什么|怎么|[?？]|吗[。！! ]*$", prompt):
        return
    explicit = re.search(r"(?:项目|节点|阶段|任务|工作|会话|project-advance|请|帮我|开始|^)[ ，,]*(?:结尾|收尾|收口|结项|扫尾)(?:项目|任务|阶段|节点|吧|一下|了|[。！!，, ]|$)", prompt)
    claim = re.search(r"(项目|节点|阶段|本次会话|任务).{0,10}(已完成|可以结束|收口完成|全部完成|已交付)|(?:已推送|推送成功|已提交并推送).{0,50}(?:分支|仓库|GitHub|Gitee|远端)|(?:远端|双端).{0,20}(读回|一致).{0,30}工作区干净",reply,re.S)
    if explicit or (prompt and (claim or re.search(r"节点收尾.{0,100}已(?:推送|同步)", reply, re.S))):
        return {"decision":"block","reason":(
            "自动收尾复核，仅提醒一次，不是用户的新授权。仅按原请求和原授权核查，"
            "不因提醒执行写入、推送、删除或重试。非项目任务或仅咨询时直接结束。"
            "读取 project-advance 节点指南，核实原单、日志、关联资料、同步回执、清场和精简。"
            "简报证据或未完成原因，不能把缺项报成完成。")}


if __name__ == "__main__":
    try:
        result = check(json.load(sys.stdin))
    except (ValueError, OSError, AttributeError, TypeError, RecursionError):
        result = None
    print(json.dumps(result or {}, ensure_ascii=False))
