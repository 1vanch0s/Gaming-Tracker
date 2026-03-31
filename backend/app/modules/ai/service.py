from app.modules.ai.provider import get_ai_provider
from app.schemas.ai import TaskSuggestionRequest, TaskSuggestionResponse


async def suggest_task(payload: TaskSuggestionRequest) -> TaskSuggestionResponse:
    provider = get_ai_provider()
    return await provider.suggest_task(payload)
