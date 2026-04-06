from pydantic import BaseModel, Field


class TaskSuggestionRequest(BaseModel):
    goal: str
    context: str | None = None


class TaskSuggestionResponse(BaseModel):
    title: str
    description: str
    priority: str = 'medium'


class ExpandTaskRequest(BaseModel):
    text: str = Field(min_length=1, max_length=1000)


class ExpandTaskResponse(BaseModel):
    title: str
    description: str
    subtasks: list[str] = Field(default_factory=list)