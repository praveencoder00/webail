
from app.services.gmail_query_service import (
    filter_emails,
    get_priority_emails,
    get_emails_needing_reply,
    get_email_tasks,
    get_upcoming_deadlines,
)


emails = [
    {
        "email_id": "email_001",
        "sender": "professor@example.com",
        "subject": "Project submission",
        "analysis": {
            "priority": "high",
            "needs_reply": False,
            "security_concern": False,
            "tasks": [
                {
                    "title": "Submit project report",
                    "description": "Submit electronics project report",
                    "deadline": "2026-12-05",
                    "priority": "high",
                }
            ],
        },
    },
    {
        "email_id": "email_002",
        "sender": "manager@example.com",
        "subject": "Meeting invitation",
        "analysis": {
            "priority": "high",
            "needs_reply": True,
            "security_concern": False,
            "tasks": [],
        },
    },
    {
        "email_id": "email_003",
        "sender": "offers@example.com",
        "subject": "Special discount",
        "analysis": {
            "priority": "low",
            "needs_reply": False,
            "security_concern": False,
            "tasks": [],
        },
    },
]


print("\n--- PRIORITY EMAILS ---")
print([e["email_id"] for e in get_priority_emails(emails)])

print("\n--- EMAILS NEEDING REPLY ---")
print([e["email_id"] for e in get_emails_needing_reply(emails)])

print("\n--- ALL EXTRACTED TASKS ---")
print(get_email_tasks(emails))

print("\n--- UPCOMING DEADLINES ---")
print(get_upcoming_deadlines(emails))

print("\n--- PROFESSOR EMAILS ---")
print([
    e["email_id"]
    for e in filter_emails(emails, sender="professor")
])
