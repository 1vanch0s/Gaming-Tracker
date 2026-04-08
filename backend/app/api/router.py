from fastapi import APIRouter

from app.modules.ai.router import router as ai_router
from app.modules.challenges.router import router as challenges_router
from app.modules.friends.router import router as friends_router
from app.modules.health.router import router as health_router
from app.modules.tasks.router import router as tasks_router
from app.modules.users.router import router as users_router

api_router = APIRouter()
api_router.include_router(health_router, tags=["health"])
api_router.include_router(users_router, prefix="/users", tags=["users"])
api_router.include_router(tasks_router, prefix="/tasks", tags=["tasks"])
api_router.include_router(friends_router, prefix="/friends", tags=["friends"])
api_router.include_router(challenges_router, prefix="/challenges", tags=["challenges"])
api_router.include_router(ai_router, prefix="/ai", tags=["ai"])