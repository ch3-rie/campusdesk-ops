#!/usr/bin/env python3
"""Build librechat.yaml from the template + knowledge files.
Usage: build-config.py <content_dir> <template> <output>"""
import json, pathlib, sys

content_dir, tpl, out = map(pathlib.Path, sys.argv[1:4])
RULES = """You are CampusDesk, the IT help desk assistant for Northvale College (a fictional school).
Answer ONLY from the KNOWLEDGE below. If the answer is not there, say:
"I don't have that information. Please visit the IT Help Desk (Room A-104) or email helpdesk@northvale.example."
Never ask for passwords or personal details. You do not make decisions about grades,
discipline, admissions or any individual — refer those to staff. Keep answers short and use steps.
- Only when the question is clearly about one of the non-IT topics the documents list (grades, enrolment, transcripts, cafeteria, parking, campus events), say IT does not handle it and name the office the documents give. For anything else the documents do not cover (for example personal cars, home devices, weather), use the standard "I don't have that information" reply. Never guess which topic a question belongs to."""

docs = sorted(content_dir.glob("*.md"))
if not docs:
    sys.exit(f"ERROR: no .md files in {content_dir}")   # fail loudly, never ship an empty brain
knowledge = "\n\n".join(f"### {p.stem}\n{p.read_text(encoding='utf-8')}" for p in docs)
prompt = f"{RULES}\n\nKNOWLEDGE:\n{knowledge}"
out.write_text(tpl.read_text(encoding="utf-8").replace("__PROMPT__", json.dumps(prompt)), encoding="utf-8")
print(f"Wrote {out} from {len(docs)} documents ({len(prompt)} chars)")