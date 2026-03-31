from pydantic import BaseModel


class TaskSuggestionRequest(BaseModel):
    goal: str
    context: str | None = None


class TaskSuggestionResponse(BaseModel):
    title: str
    description: str
    priority: str = 'medium'
