"""Read LLM for Zotero paper chats from the default Windows profile."""

import argparse
import configparser
import json
import os
import re
import shutil
import sqlite3
import sys
import tempfile
from contextlib import closing
from itertools import groupby
from pathlib import Path


PAGE_CHARS = 8000


def zotero_database():
    root = Path(os.environ["APPDATA"]) / "Zotero" / "Zotero"
    profiles = configparser.ConfigParser()
    profiles.read(root / "profiles.ini", encoding="utf-8")
    (profile,) = [p for p in profiles.values() if p.get("Default") == "1"]
    prefs = (root / profile["Path"] / "prefs.js").read_text(encoding="utf-8")
    if 'user_pref("extensions.zotero.useDataDir", true)' in prefs:
        match = re.search(r'^user_pref\("extensions\.zotero\.dataDir", (.+)\);$', prefs, re.M)
        if not match:
            raise ValueError("Zotero's custom data directory is missing from prefs.js")
        return Path(json.loads(match[1])) / "zotero.sqlite"
    return Path.home() / "Zotero" / "zotero.sqlite"


def snapshot(directory):
    # Zotero locks the live database. SQLite needs its committed WAL frames too.
    source = zotero_database()
    wal = source.with_suffix(".sqlite-wal")
    target = Path(directory) / source.name
    modified = source.stat().st_mtime_ns
    frames = wal.read_bytes() if wal.exists() else None
    shutil.copyfile(source, target)
    current = wal.read_bytes() if wal.exists() else None
    if frames != current or source.stat().st_mtime_ns != modified:
        raise RuntimeError("Zotero changed during the snapshot. Retry the read.")
    if frames is not None:
        (target.parent / wal.name).write_bytes(frames)
    return target


def paper_messages(db, args):
    db.row_factory = sqlite3.Row
    return db.execute("""
        SELECT 'upstream:' || p.conversation_key AS chat, m.role,
               datetime(m.timestamp / 1000, 'unixepoch', 'localtime') AS time,
               CASE WHEN m.role = 'user' OR :chat IS NOT NULL THEN m.text END AS text
        FROM llm_for_zotero_paper_conversations p
        JOIN llm_for_zotero_conversation_registry r ON r.conversation_id = p.conversation_id
        JOIN llm_for_zotero_chat_messages m ON m.conversation_id = p.conversation_id
        WHERE p.library_id = :library_id AND p.paper_item_id = :item_id
          AND COALESCE(p.webchat_session, 0) = 0 AND r.valid = 1
          AND (:chat IS NULL OR 'upstream:' || p.conversation_key = :chat)
          AND m.role IN ('user', 'assistant')
          AND NOT EXISTS (
              SELECT 1 FROM llm_for_zotero_pending_deletions d
              WHERE d.conversation_id = p.conversation_id AND d.kind = 'conversation'
          )
        ORDER BY p.last_activity_at DESC, p.conversation_key DESC, m.timestamp, m.id
    """, vars(args)).fetchall()


def read_command(args, chat, number, offset=0):
    command = (
        f"python scripts/read-paper-chats.py --library-id {args.library_id} "
        f"--item-id {args.item_id} --chat {chat} --from-message {number}"
    )
    return f"{command} --offset {offset}" if offset else command


def list_chats(args, rows):
    chats = []
    for chat, group in groupby(rows, key=lambda row: row["chat"]):
        messages = list(group)
        questions = [
            {"text": row["text"], "read": read_command(args, chat, number)}
            for number, row in enumerate(messages, 1)
            if row["role"] == "user"
        ]
        if questions:
            chats.append({
                "chat": chat,
                "lastActivity": messages[-1]["time"],
                "messageCount": len(messages),
                "questions": questions,
            })
    return {"conversations": chats}


def read_page(args, rows):
    if not 1 <= args.from_message <= len(rows):
        raise SystemExit("Chat or message not found for this paper.")
    offset = args.offset
    if not 0 <= offset <= len(rows[args.from_message - 1]["text"]):
        raise SystemExit("Offset outside the selected message.")
    result = {"chat": args.chat, "messages": []}
    remaining = PAGE_CHARS
    for number in range(args.from_message, len(rows) + 1):
        if remaining == 0:
            result["next"] = read_command(args, args.chat, number)
            break
        row = rows[number - 1]
        end = offset + remaining
        text = row["text"][offset:end]
        result["messages"].append({
            "message": number,
            "role": row["role"],
            "time": row["time"],
            "text": text,
        })
        if end < len(row["text"]):
            result["next"] = read_command(args, args.chat, number, end)
            break
        remaining -= len(text)
        offset = 0
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--library-id", type=int, required=True)
    parser.add_argument("--item-id", type=int, required=True)
    parser.add_argument("--chat")
    parser.add_argument("--from-message", type=int, default=1)
    parser.add_argument("--offset", type=int, default=0)
    args = parser.parse_args()
    if not args.chat and (args.from_message != 1 or args.offset):
        parser.error("--from-message and --offset require --chat")
    with tempfile.TemporaryDirectory() as directory:
        path = snapshot(directory)
        with closing(sqlite3.connect(path.as_uri() + "?mode=ro", uri=True)) as db:
            rows = paper_messages(db, args)
    result = read_page(args, rows) if args.chat else list_chats(args, rows)
    sys.stdout.reconfigure(encoding="utf-8")
    print(json.dumps(result, ensure_ascii=False))


if __name__ == "__main__":
    main()
