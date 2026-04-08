from pydantic import BaseModel


class ChallengeResponse(BaseModel):
    id: str
    kind: str
    title: str
    subtitle: str
    status: str
    progress: float
    participants: int