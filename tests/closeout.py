"""Offline fixtures for the optional Stop reminder."""
import json
import os
from pathlib import Path
import runpy
import tempfile

check = runpy.run_path(str(Path(__file__).resolve().parents[1]/"scripts/check-closeout.py"))["check"]
with tempfile.TemporaryDirectory() as home:
    os.environ["CODEX_HOME"] = home
    path = Path(home)/"sessions"/"sample.jsonl"
    path.parent.mkdir()
    def run(prompt,reply="可以结束了。",active=False,turn="a"):
        rows=[dict(type="event_msg",payload=dict(type="task_started",turn_id="a")),
              dict(type="response_item",payload=dict(role="user",content=[dict(type="input_text",text=prompt)]))]
        path.write_text("".join(json.dumps(r)+"\n" for r in rows))
        return check(dict(hook_event_name="Stop",turn_id=turn,stop_hook_active=active,
                          transcript_path=str(path),last_assistant_message=reply))

    for text in ("结尾项目","请收尾","结尾吧","$project-advance 结尾吧","项目收尾","节点收口","结项"):
        assert run(text)["decision"]=="block"
    assert run("完成修改","已推送到 GitHub，工作区干净。")
    assert run("完成修改","本次会话可以结束了。")
    assert not run("结尾吧",active=True)
    assert not run("结尾吧",turn="other")
    assert not run("结尾吧","请确认本次范围")
    for text in ("继续","只读检查","项目可以结束了吗？","结尾需要做什么","不要收尾"):
        assert not run(text,"项目已完成。" if text!="结尾需要做什么" else "按指南执行")
    assert not run("结尾吧","节点收尾｜原单和日志已读回，关联资料已查，未授权同步、清场，精简待核实。")
    assert run("结尾吧","节点收尾 原单 日志 关联 清场 精简")
    assert run("结尾吧","节点收尾 原单 日志 关联 同步 清场")
    assert not run("不用收尾","项目已完成")
    assert not run("继续","任务已完成")
    assert run("结尾项目，不要删除文件")
    sent = "节点收尾｜原单和日志已检查，关联资料一致，已推送到 GitHub，清场已核对，精简无候选。"
    assert run("结尾吧", sent)
    assert run("结尾吧", sent+"逐端读回一致。")
    assert run("结尾吧", sent+"已回填。")
    assert not run("结尾吧", sent+"逐端读回一致，已回填。")
    assert not run("解释函数","输出正常")
    def desktop(text, namespace="codex_app"):
        rows = [dict(type="event_msg",payload=dict(type="task_started",turn_id="b")),
                dict(type="response_item",payload=dict(role="user",content=[
                    dict(type="input_text",text="# AGENTS.md instructions 只读")])),
                dict(type="response_item",payload=dict(type="function_call_output",namespace=namespace,
                    name="create_thread",output="<codex_delegation>\n  <source_thread_id>abc</source_thread_id>"
                    f"\n  <input>{text}</input>\n</codex_delegation>"))]
        path.write_text("".join(json.dumps(r)+"\n" for r in rows))
        return check(dict(hook_event_name="Stop",turn_id="b",stop_hook_active=False,
                          transcript_path=str(path),last_assistant_message="可以结束了"))
    assert desktop("结尾项目。")
    assert not desktop("继续")
    assert not desktop("结尾项目。","other")
print("Stop reminder scenarios passed")
