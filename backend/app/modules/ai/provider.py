from __future__ import annotations

from abc import ABC, abstractmethod

from app.core.config import settings
from app.schemas.ai import TaskSuggestionRequest, TaskSuggestionResponse


class AIProvider(ABC):
    @abstractmethod
    async def suggest_task(self, payload: TaskSuggestionRequest) -> TaskSuggestionResponse:
        raise NotImplementedError


class MockAIProvider(AIProvider):
    async def suggest_task(self, payload: TaskSuggestionRequest) -> TaskSuggestionResponse:
        title = f"Первый шаг: {payload.goal.strip()[:60]}"
        description = (
            "Разбей цель на маленькое действие на 20-30 минут и начни с него. "
            f"Контекст: {payload.context or 'не указан'}"
        )
        return TaskSuggestionResponse(title=title, description=description, priority='medium')


class OpenAIProvider(AIProvider):
    async def suggest_task(self, payload: TaskSuggestionRequest) -> TaskSuggestionResponse:
        raise NotImplementedError('OpenAI provider is not implemented yet')


def get_ai_provider() -> AIProvider:
    if settings.ai_provider == 'mock':
        return MockAIProvider()
    if settings.ai_provider == 'openai':
        return OpenAIProvider()
    return MockAIProvider()
