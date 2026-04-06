from __future__ import annotations

import json
from abc import ABC, abstractmethod

import httpx
from fastapi import HTTPException, status

from app.core.config import settings
from app.schemas.ai import (
    ExpandTaskRequest,
    ExpandTaskResponse,
    TaskSuggestionRequest,
    TaskSuggestionResponse,
)


class AIProvider(ABC):
    @abstractmethod
    async def suggest_task(self, payload: TaskSuggestionRequest) -> TaskSuggestionResponse:
        raise NotImplementedError

    @abstractmethod
    async def expand_task(self, payload: ExpandTaskRequest) -> ExpandTaskResponse:
        raise NotImplementedError


class MockAIProvider(AIProvider):
    async def suggest_task(self, payload: TaskSuggestionRequest) -> TaskSuggestionResponse:
        title = f"Первый шаг: {payload.goal.strip()[:60]}"
        description = (
            "Разбей цель на маленькое действие на 20-30 минут и начни с него. "
            f"Контекст: {payload.context or 'не указан'}"
        )
        return TaskSuggestionResponse(
            title=title,
            description=description,
            priority='medium',
        )

    async def expand_task(self, payload: ExpandTaskRequest) -> ExpandTaskResponse:
        text = payload.text.strip()

        return ExpandTaskResponse(
            title=text[:80] if text else "Новая задача",
            description=f"Задача: {text}" if text else "Описание не указано",
            subtasks=[
                "Уточнить ожидаемый результат",
                "Разбить задачу на маленькие шаги",
                "Приступить к первому шагу",
            ],
        )


class DeepSeekProvider(AIProvider):
    async def suggest_task(self, payload: TaskSuggestionRequest) -> TaskSuggestionResponse:
        prompt = (
            "Помоги оформить задачу для трекера задач. "
            "Верни строго JSON вида: "
            '{"title":"...", "description":"...", "priority":"low|medium|high"}\n\n'
            f"Цель: {payload.goal}\n"
            f"Контекст: {payload.context or 'не указан'}"
        )

        data = await self._chat_json(
            system_prompt=(
                "Ты помощник для task tracker приложения. "
                "Отвечай строго JSON без пояснений. "
                "Отвечай на том же языке, что и пользователь. "
                "Если пользователь пишет по-русски — отвечай по-русски. "
                "Если пользователь пишет по-английски — отвечай по-английски."
            ),
            user_prompt=prompt,
            max_tokens=300,
        )

        title = str(data.get('title', '')).strip() or payload.goal.strip()[:80]
        description = str(data.get('description', '')).strip() or payload.goal.strip()
        priority = str(data.get('priority', 'medium')).strip().lower()

        if priority not in {'low', 'medium', 'high'}:
            priority = 'medium'

        return TaskSuggestionResponse(
            title=title,
            description=description,
            priority=priority,
        )

    async def expand_task(self, payload: ExpandTaskRequest) -> ExpandTaskResponse:
        prompt = (
            "Оформи пользовательскую мысль как нормальную задачу для task tracker.\n"
            "Верни строго JSON вида:\n"
            '{'
            '"title":"...",'
            '"description":"...",'
            '"subtasks":["...", "..."]'
            '}\n\n'
            f"Текст задачи: {payload.text}"
        )

        data = await self._chat_json(
            system_prompt=(
                "Ты помогаешь пользователю формулировать задачи. "
                "Отвечай строго JSON без пояснений. "
                "Если во входном тексте есть русский язык — отвечай по-русски. "
                "Иначе отвечай на языке пользователя. "
                "title должен быть коротким и понятным. "
                "description — 1-3 предложения. "
                "subtasks — от 0 до 5 коротких шагов."
),
            user_prompt=prompt,
            max_tokens=500,
        )

        title = str(data.get('title', '')).strip() or payload.text.strip()[:80]
        description = str(data.get('description', '')).strip()
        subtasks_raw = data.get('subtasks', [])

        if not isinstance(subtasks_raw, list):
            subtasks_raw = []

        subtasks = [
            str(item).strip()
            for item in subtasks_raw
            if str(item).strip()
        ][:5]

        return ExpandTaskResponse(
            title=title,
            description=description,
            subtasks=subtasks,
        )

    async def _chat_json(
        self,
        *,
        system_prompt: str,
        user_prompt: str,
        max_tokens: int,
    ) -> dict:
        if not settings.deepseek_api_key:
            raise HTTPException(
                status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                detail='DeepSeek API key is not configured',
            )

        url = f"{settings.deepseek_base_url.rstrip('/')}/chat/completions"

        headers = {
            'Authorization': f'Bearer {settings.deepseek_api_key}',
            'Content-Type': 'application/json',
        }

        payload = {
            'model': settings.deepseek_model,
            'messages': [
                {'role': 'system', 'content': system_prompt},
                {'role': 'user', 'content': user_prompt},
            ],
            'temperature': 0.7,
            'max_tokens': max_tokens,
            'response_format': {'type': 'json_object'},
        }

        try:
            async with httpx.AsyncClient(timeout=30.0) as client:
                response = await client.post(url, headers=headers, json=payload)

            if response.status_code >= 400:
                raise HTTPException(
                    status_code=status.HTTP_502_BAD_GATEWAY,
                    detail=f'DeepSeek API error: {response.text}',
                )

            response_data = response.json()
            content = response_data['choices'][0]['message']['content']

            if not content:
                raise HTTPException(
                    status_code=status.HTTP_502_BAD_GATEWAY,
                    detail='DeepSeek returned empty content',
                )

            parsed = json.loads(content)

            if not isinstance(parsed, dict):
                raise HTTPException(
                    status_code=status.HTTP_502_BAD_GATEWAY,
                    detail='DeepSeek returned invalid JSON object',
                )

            return parsed

        except HTTPException:
            raise
        except json.JSONDecodeError:
            raise HTTPException(
                status_code=status.HTTP_502_BAD_GATEWAY,
                detail='Failed to parse DeepSeek JSON response',
            )
        except Exception as e:
            raise HTTPException(
                status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                detail=f'AI provider request failed: {e}',
            )


class OpenAIProvider(AIProvider):
    async def suggest_task(self, payload: TaskSuggestionRequest) -> TaskSuggestionResponse:
        raise NotImplementedError('OpenAI provider is not implemented yet')

    async def expand_task(self, payload: ExpandTaskRequest) -> ExpandTaskResponse:
        raise NotImplementedError('OpenAI provider is not implemented yet')


def get_ai_provider() -> AIProvider:
    if settings.ai_provider == 'mock':
        return MockAIProvider()
    if settings.ai_provider == 'deepseek':
        return DeepSeekProvider()
    if settings.ai_provider == 'openai':
        return OpenAIProvider()
    return MockAIProvider()