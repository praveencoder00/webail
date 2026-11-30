
from collections import defaultdict
from typing import Dict, List


class ConversationService:

    def __init__(self):
        self.conversations: Dict[str, List[dict]] = defaultdict(list)

    def get_history(
        self,
        user_id: str,
        conversation_id: str
    ) -> List[dict]:

        key = f"{user_id}:{conversation_id}"

        return self.conversations[key].copy()

    def add_message(
        self,
        user_id: str,
        conversation_id: str,
        role: str,
        content: str
    ):

        key = f"{user_id}:{conversation_id}"

        self.conversations[key].append({
            "role": role,
            "content": content
        })

        # Keep the latest 20 messages.
        self.conversations[key] = (
            self.conversations[key][-20:]
        )


conversation_service = ConversationService()
