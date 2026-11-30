
from datetime import date


def filter_emails(
    emails: list[dict],
    priority: str | None = None,
    needs_reply: bool | None = None,
    sender: str | None = None,
    security_concern: bool | None = None,
):
    results = []

    for email in emails:
        analysis = email.get("analysis", {})

        if priority and analysis.get("priority") != priority:
            continue

        if (
            needs_reply is not None
            and analysis.get("needs_reply") != needs_reply
        ):
            continue

        if sender:
            actual_sender = email.get("sender", "").lower()

            if sender.lower() not in actual_sender:
                continue

        if (
            security_concern is not None
            and analysis.get("security_concern") != security_concern
        ):
            continue

        results.append(email)

    return results


def get_priority_emails(emails: list[dict]):
    return filter_emails(
        emails,
        priority="high"
    ) + filter_emails(
        emails,
        priority="critical"
    )


def get_emails_needing_reply(emails: list[dict]):
    return filter_emails(
        emails,
        needs_reply=True
    )


def get_email_tasks(emails: list[dict]):
    tasks = []

    for email in emails:
        analysis = email.get("analysis", {})

        for task in analysis.get("tasks", []):
            tasks.append({
                **task,
                "email_id": email.get("email_id"),
                "email_subject": email.get("subject"),
                "sender": email.get("sender"),
            })

    return tasks


def get_upcoming_deadlines(emails: list[dict]):
    today = date.today().isoformat()

    tasks = get_email_tasks(emails)

    return [
        task for task in tasks
        if task.get("deadline")
        and task["deadline"] >= today
    ]
